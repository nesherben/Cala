import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/city_time.dart';
import '../domain/forecast.dart';
import '../domain/scene_mapping.dart';
import '../domain/sky_kind.dart';
import '../scene/bitmaps.dart';
import '../scene/scene_colors.dart';
import '../scene/scene_engine.dart';
import '../scene/scene_params.dart';
import 'indexed_png.dart';

/// Deja preparado el widget de inicio: una escena por cada hora que queda de
/// previsión y un índice con los textos. El widget nativo solo elige la de la
/// hora actual, sin arrancar Flutter ni conectarse.
class WidgetPublisher {
  WidgetPublisher(this._folder);

  static const _platform = MethodChannel('cala/platform');

  final Future<Directory> Function() _folder;
  Future<void> _last = Future.value();
  Object? _done;

  /// Nunca falla hacia fuera: el widget es un extra. Va en orden, para que una
  /// ciudad antigua no pise a la nueva.
  Future<void> publish(Forecast forecast) => _last = _last.then((_) async {
    final key = (
      forecast.place.name,
      forecast.place.lat,
      forecast.place.lon,
      forecast.fetchedAt,
    );
    if (key == _done) return;
    try {
      final root = await _folder();
      await compute(_render, (forecast.toJson(), '${root.path}/widget'));
      _done = key;
      await _platform.invokeMethod<void>('updateWidget');
    } catch (e) {
      // Sin espacio o sin widget disponible: se intentará en la próxima carga.
      debugPrint('Widget sin actualizar: $e');
    }
  });
}

/// Fuera de la clase: una función anónima arrastraría objetos que no se pueden
/// enviar a otro isolate.
void _render((Map<String, dynamic>, String) job) =>
    renderWidgetFiles(Forecast.fromJson(job.$1), Directory(job.$2));

/// Tamaño de la escena del widget. El nativo recorta la parte que quepa.
const widgetSceneWidth = 200, widgetSceneHeight = 120;

/// Escribe las imágenes y, al final, el índice que las hace visibles.
void renderWidgetFiles(Forecast f, Directory folder) {
  folder.createSync(recursive: true);
  final index = File('${folder.path}/index.json');
  // Si el índice actual ya es de esta previsión, no hay nada que hacer.
  final stamp =
      '${f.fetchedAt.millisecondsSinceEpoch}_${f.place.name.hashCode}';
  try {
    if ((jsonDecode(index.readAsStringSync()) as Map)['stamp'] == stamp) return;
  } catch (_) {
    // Primera vez o archivo dañado: se genera.
  }
  final city = CityTime(f.place.timezone);
  final engine = SceneEngine(widgetSceneWidth, widgetSceneHeight);
  final hours = <Map<String, Object>>[], used = <String>{'index.json'};
  final from = f.fetchedAt.subtract(const Duration(hours: 1));
  for (final day in f.days) {
    for (final slot in city.slots(day.date, f.hours)) {
      final p = slot.point;
      if (p == null || !slot.timeUtc.isAfter(from)) continue;
      final scene = sceneFor(city, day, slot);
      final state = SceneState()..advance(scene, snap: true);
      final middle = scene.hour + .5;
      final dark = middle < scene.sunrise || middle > scene.sunset;
      final palette = engine.render(state, 4);
      final colors = SceneColors(palette);
      final name = '${stamp}_${slot.timeUtc.millisecondsSinceEpoch}.png';
      File('${folder.path}/$name').writeAsBytesSync(
        encodeIndexedPng(engine.pixels, engine.width, engine.height, colors),
      );
      used.add(name);
      hours.add({
        'time': slot.timeUtc.millisecondsSinceEpoch,
        'hour': slot.hour,
        'temp': p.temp.round(),
        'sky': p.sky.label,
        'kind': p.sky == SkyKind.clear && dark ? 'moon' : p.sky.name,
        'min': day.min.round(),
        'max': day.max.round(),
        'image': name,
        'colors': [...colors.argb, colors.soft],
      });
    }
  }
  final draft = File('${index.path}.tmp')
    ..writeAsStringSync(
      jsonEncode({
        'stamp': stamp,
        'city': f.place.name,
        'hours': hours,
        'icons': {
          for (final e in skyBitmaps.entries) e.key.name: e.value,
          'moon': moonBitmap,
        },
        'digits': digitBitmaps,
        'degree': degreeBitmap,
        'minus': minusBitmap,
      }),
      flush: true,
    );
  draft.renameSync(index.path);
  for (final file in folder.listSync().whereType<File>()) {
    if (!used.contains(file.uri.pathSegments.last)) {
      try {
        file.deleteSync();
      } on FileSystemException {
        // Lo borrará la próxima vez.
      }
    }
  }
}

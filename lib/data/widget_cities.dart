import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/units.dart';
import '../domain/diary.dart';
import '../domain/forecast.dart';
import '../domain/landscape.dart';
import '../domain/place.dart';
import 'weather_repository.dart';
import 'widget_publisher.dart';

/// Los widgets que siguen siempre a una ciudad y no a la de la aplicación. Se elige en
/// `WidgetCityActivity.kt`, que lee la lista de aquí y anota la elegida de cada widget.
class WidgetCities {
  WidgetCities(this._folder, this._repository, this._publisher);

  static const _platform = MethodChannel('cala/platform');

  final Future<Directory> Function() _folder;
  final WeatherRepository _repository;
  final WidgetPublisher _publisher;
  Future<void> _last = Future.value();

  /// La ubicación del móvil cambia de coordenadas, pero sigue siendo la misma entrada.
  static String idOf(Place p) => p.isHere ? 'here' : '${p.lat}_${p.lon}';

  /// En fila: dos a la vez pedirían lo mismo a la red. Nunca falla hacia fuera.
  Future<void> _inOrder(Future<void> Function(String root) job) =>
      _last = _last.then((_) async {
        try {
          await job((await _folder()).path);
        } catch (e) {
          debugPrint('Ciudades de los widgets sin actualizar: $e');
        }
      });

  /// Deja la lista a mano del lado nativo y borra lo de las que ya no están.
  Future<void> save(List<Place> places) => _inOrder((root) async {
    final text = jsonEncode([
      for (final p in places) {'id': idOf(p), 'name': p.name},
    ]);
    final file = File('$root/widget_cities.json');
    if (!file.existsSync() || file.readAsStringSync() != text) {
      File('${file.path}.tmp')
        ..writeAsStringSync(text, flush: true)
        ..renameSync(file.path);
      // Un widget de una ciudad quitada vuelve a seguir a la aplicación.
      if (_pinned(root).isNotEmpty) {
        await _platform.invokeMethod<void>('updateWidget');
      }
    }
    _clean(root, places);
  });

  /// Lo de ahora de las ciudades recién fijadas, con lo guardado: sin red ni esperar turno.
  Future<void> preview(
    List<Place> places,
    Units units, {
    required bool festive,
    required LandscapeChoice landscape,
  }) async {
    try {
      final pinned = _pinned((await _folder()).path);
      for (final place in places) {
        final id = idOf(place);
        if (!pinned.contains(id)) continue;
        final forecast = await _repository.saved(place);
        if (forecast == null ||
            DateTime.now().difference(forecast.fetchedAt) > staleAfter) {
          continue;
        }
        await _publisher.preview(
          forecast,
          units,
          festive: festive,
          landscape: landscape,
          city: id,
        );
      }
    } catch (e) {
      debugPrint('Ciudades de los widgets sin adelantar: $e');
    }
  }

  /// Prepara las imágenes de las ciudades fijadas. [current] es la previsión que ya se
  /// tiene; las demás se piden, o salen de lo guardado si no han caducado.
  Future<void> update(
    List<Place> places,
    Forecast current,
    Units units, {
    required bool festive,
    required LandscapeChoice landscape,
  }) => _inOrder((root) async {
    await _saveDiaryWeather(root, places, current);
    final pinned = _pinned(root);
    _clean(root, places);
    for (final place in places) {
      final id = idOf(place);
      if (!pinned.contains(id)) continue;
      try {
        final forecast = id == idOf(current.place)
            ? current
            : (await _repository.load(place)).forecast;
        await _publisher.publish(
          forecast,
          units,
          festive: festive,
          landscape: landscape,
          city: id,
        );
      } catch (_) {
        // Sin red y sin nada guardado: las demás ciudades siguen.
      }
    }
  });

  /// El tiempo de cada hora, para marcar el día desde el widget del diario. Como en la app,
  /// el del lugar del móvil si está en la lista y, si no, el de la última ciudad.
  Future<void> _saveDiaryWeather(
    String root,
    List<Place> places,
    Forecast current,
  ) async {
    try {
      final here = places.where((p) => p.isHere).firstOrNull;
      final forecast = here == null || current.place.isHere
          ? current
          : await _repository.saved(here);
      final file = File('$root/diary_weather.json');
      if (forecast == null) {
        if (file.existsSync()) file.deleteSync();
        return;
      }
      File('${file.path}.tmp')
        ..writeAsStringSync(jsonEncode(diaryHours(forecast)), flush: true)
        ..renameSync(file.path);
    } catch (e) {
      debugPrint('Tiempo del diario sin guardar: $e');
    }
  }

  /// Si algún widget se queda siempre en ella.
  Future<bool> isPinned(Place place) async =>
      _pinned((await _folder()).path).contains(idOf(place));

  /// La ciudad del widget tocado para abrir la aplicación. Solo contesta una vez.
  Future<String?> touched() async {
    try {
      return await _platform.invokeMethod<String>('cityTouch');
    } catch (_) {
      return null;
    }
  }

  /// Por cada widget, la suya. El archivo lo escribe el lado nativo.
  static Set<String> _pinned(String root) {
    try {
      final all = jsonDecode(File('$root/widget_pins.json').readAsStringSync());
      return {...(all as Map).values.cast<String>()};
    } catch (_) {
      return const {};
    }
  }

  static void _clean(String root, List<Place> places) {
    final pinned = _pinned(root);
    final used = {
      for (final p in places)
        if (pinned.contains(idOf(p))) 'widget_${idOf(p)}',
    };
    for (final d in Directory(root).listSync().whereType<Directory>()) {
      final name = d.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      if (!name.startsWith('widget_') || used.contains(name)) continue;
      d.deleteSync(recursive: true);
      final sizes = File('$root/${name}_sizes.json');
      if (sizes.existsSync()) sizes.deleteSync();
    }
  }
}

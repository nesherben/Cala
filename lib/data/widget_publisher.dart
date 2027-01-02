import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/units.dart';
import '../domain/city_time.dart';
import '../domain/forecast.dart';
import '../domain/landscape.dart';
import '../domain/scene_mapping.dart';
import '../domain/sky_sign.dart';
import '../domain/weather_icon.dart';
import '../scene/bitmaps.dart';
import '../scene/cat_play.dart';
import '../scene/painters/digit_painter.dart';
import '../scene/lcd.dart';
import '../scene/palettes.dart';
import '../scene/pet_strip.dart';
import '../scene/scene_colors.dart';
import '../scene/scene_engine.dart';
import '../scene/scene_params.dart';
import '../scene/snapshot.dart';
import 'indexed_png.dart';
import 'wallpaper_look.dart';

/// Deja preparado el widget de inicio: una escena por cada hora que queda de
/// previsión, compuesta a la medida del widget, y un índice con los datos. El widget
/// nativo solo elige la de la hora actual, sin arrancar Flutter ni conectarse.
class WidgetPublisher {
  WidgetPublisher(this._folder);

  static const _platform = MethodChannel('cala/platform');

  final Future<Directory> Function() _folder;
  Future<void> _last = Future.value();

  /// Por carpeta: la de la ciudad de la aplicación y las de las fijadas.
  final _done = <String, Object>{}, _wanted = <String, Object>{};

  /// Nunca falla hacia fuera: el widget es un extra. Va en orden, para que una
  /// ciudad antigua no pise a la nueva, y solo se dibuja la última pedida. [city] es
  /// la de los widgets que siguen a una fija (`widget_cities.dart`).
  Future<void> publish(
    Forecast forecast,
    Units units, {
    bool festive = true,
    LandscapeChoice landscape = LandscapeChoice.auto,
    String? city,
  }) {
    final name = city == null ? 'widget' : 'widget_$city';
    final job = _wanted[name] = (forecast, units, festive, landscape);
    return _last = _last.then((_) async {
      if (job == _wanted[name]) {
        await _publish(name, forecast, units, festive, landscape);
      }
    });
  }

  /// Solo lo de ahora de una ciudad fija recién elegida, sin esperar turno: lo demás viene
  /// detrás, con [publish].
  Future<void> preview(
    Forecast forecast,
    Units units, {
    required bool festive,
    required LandscapeChoice landscape,
    required String city,
  }) async {
    try {
      final folder = Directory('${(await _folder()).path}/widget_$city');
      // Al dibujarse por primera vez, el widget anota sus medidas.
      for (var i = 0; i < 2; i++) {
        if (!await _first(folder, forecast, units, festive, landscape)) return;
        // Si [publish] acababa justo entonces, su índice se ha perdido: que lo repase.
        _done.remove('widget_$city');
      }
    } catch (e) {
      debugPrint('Widget sin adelantar: $e');
    }
  }

  /// `true` si hacía falta y el widget ya lo enseña.
  Future<bool> _first(
    Directory folder,
    Forecast forecast,
    Units units,
    bool festive,
    LandscapeChoice landscape,
  ) async {
    final drawn = await compute(_render, (
      forecast.toJson(),
      folder.path,
      units,
      festive,
      landscape,
      lcd,
      townsOn,
      DateTime.now(),
    ));
    if (drawn) await _platform.invokeMethod<void>('updateWidget');
    return drawn;
  }

  Future<void> _publish(
    String name,
    Forecast forecast,
    Units units,
    bool festive,
    LandscapeChoice landscape,
  ) async {
    var busy = false;
    try {
      final root = await _folder();
      final folder = Directory('${root.path}/$name');
      // Dos vueltas como mucho: al dibujarse por primera vez, el widget anota
      // sus medidas, y con ellas se repite.
      for (var i = 0; i < 2; i++) {
        final key = (
          forecast.place.name,
          forecast.place.lat,
          forecast.place.lon,
          forecast.fetchedAt,
          units.temperature,
          festive,
          lcd,
          landscapeOf(forecast, landscape, forecast.fetchedAt),
          widgetSizes(folder).toString(),
          wallSize(folder),
          wallDesign(folder),
          petGifts(folder),
        );
        // La carpeta se borra si nadie la usa, y puede volver a hacer falta.
        if (key == _done[name] && folder.existsSync()) return;
        busy = true;
        await _busy(true);
        // Dibujarlo todo tarda: primero, lo que se ve.
        await _first(folder, forecast, units, festive, landscape);
        await compute(_render, (
          forecast.toJson(),
          folder.path,
          units,
          festive,
          landscape,
          lcd,
          townsOn,
          null,
        ));
        _done[name] = key;
        await _platform.invokeMethod<void>('updateWidget');
      }
    } catch (e) {
      // Sin espacio o sin widget disponible: se intentará en la próxima carga.
      debugPrint('Widget sin actualizar: $e');
    } finally {
      if (busy) await _busy(false);
    }
  }

  /// Al cerrar la aplicación a medias, el lado nativo encarga lo que quede.
  static Future<void> _busy(bool on) async {
    try {
      await _platform.invokeMethod<void>('publishing', on);
    } catch (_) {
      // Sin lado nativo, en las pruebas.
    }
  }
}

/// Fuera de la clase: una función anónima arrastraría objetos que no se pueden
/// enviar a otro isolate.
bool _render(
  (
    Map<String, dynamic>,
    String,
    Units,
    bool,
    LandscapeChoice,
    bool,
    bool,
    DateTime?,
  )
  job,
) {
  lcd = job.$6;
  townsOn = job.$7;
  return renderWidgetFiles(
    Forecast.fromJson(job.$1),
    Directory(job.$2),
    job.$3,
    job.$4,
    job.$5,
    job.$8,
  );
}

typedef SceneSize = (int width, int height);

/// Formatos para antes de conocer las medidas del widget, o recién cambiadas:
/// 2×1, 4×1, 2×2 y 4×2 celdas. El nativo usa el más parecido.
const defaultWidgetSizes = <SceneSize>[
  (92, 52),
  (196, 52),
  (92, 106),
  (200, 90),
];

/// Las medidas exactas de los widgets puestos, que anota el lado nativo al
/// dibujarlos. Están junto a la carpeta y no dentro: ahí se borraría.
List<SceneSize> widgetSizes(Directory folder) {
  try {
    final list = jsonDecode(
      File('${folder.path}_sizes.json').readAsStringSync(),
    ) as List;
    return [
      for (final [int w, int h] in list.cast<List<dynamic>>().take(12))
        if (w >= 30 && h >= 20 && w <= 600 && h <= 600) (w, h),
    ];
  } catch (_) {
    // Aún no hay ningún widget puesto.
    return const [];
  }
}

/// La medida del fondo de pantalla, que anota `CalaWallpaper.kt` si se ha puesto o se va a
/// poner; si no, `null`. Solo lo hay de la ciudad de la aplicación.
SceneSize? wallSize(Directory folder) {
  try {
    final [w as int, h as int] =
        jsonDecode(File('${folder.path}_wall.json').readAsStringSync()) as List;
    return w >= 60 && h >= 60 && w <= 600 && h <= 600 ? (w, h) : null;
  } catch (_) {
    return null;
  }
}

/// El paisaje a gusto del fondo que sigue la hora y el tiempo (`wallpaper_look.dart`), o
/// `null` si es el de la aplicación.
WallpaperDesign? wallDesign(Directory folder) {
  try {
    final j = jsonDecode(
      File('${folder.parent.path}/wallpaper.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    return designFromJson(j['linked'] as Map<String, dynamic>?);
  } catch (_) {
    return null;
  }
}

/// Los regalos que tiene ya la mascota del inicio, que anota `PetWishes.kt`. Son los mismos
/// en todas las ciudades.
int petGifts(Directory folder) {
  try {
    final n = jsonDecode(
      File('${folder.parent.path}/pet_gifts.json').readAsStringSync(),
    );
    return (n as int).clamp(0, PetGift.values.length);
  } catch (_) {
    return 0;
  }
}

/// Horas con fondo de pantalla: después de dos días se repiten.
const _wallHours = 48;

/// Horas con la tira del gato.
const _petHours = 48;

/// Horas que se dibujan también en los formatos por defecto.
const _defaultHours = 36;

/// Se sube al cambiar el dibujo o el índice: así, al actualizar la aplicación,
/// no quedan imágenes de la versión anterior.
const _version = 'v95';

/// Siempre la misma para el mismo nombre. `Object.hash` cambia en cada arranque
/// y obligaría a dibujarlo todo de nuevo.
int _hash(String s) => s.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x3fffffff);

/// Corto, para los nombres de archivo.
String _landId(Landscape l) =>
    '${l.kind.index}-${l.coast ? 1 : 0}${l.size}${l.height}'
    '${l.style.index}${l.season.index}_${l.shore}_${l.green}'
    '${l.town == null ? '' : '_${l.town!.name}'}';

/// Desde aquí el widget avisa de que los datos son viejos.
const staleAfter = Duration(hours: 24);

/// De golpe: si Android corta la tarea a medias, no queda una imagen incompleta.
void _save(String path, List<int> bytes) =>
    File('$path.${DateTime.now().microsecondsSinceEpoch}.tmp')
      ..writeAsBytesSync(bytes)
      ..renameSync(path);

/// Las imágenes de las que habla un índice.
Set<String> _imagesOf(Map<dynamic, dynamic> index) => {
  for (final h in (index['hours'] as List).cast<Map<dynamic, dynamic>>()) ...[
    ...(h['images'] as Map).values.cast<String>(),
    ?h['wall'] as String?,
    ?h['pet'] as String?,
  ],
};

/// Si están todas. Un apagón puede dejar alguna vacía: esa no cuenta.
bool _complete(Directory folder, Map<dynamic, dynamic> index) => {
  for (final f in folder.listSync().whereType<File>())
    if (f.lengthSync() > 0) f.uri.pathSegments.last,
}.containsAll(_imagesOf(index));

/// Cuánto se respeta una imagen que no es de este índice.
const sparedFor = Duration(minutes: 5);

/// Lo que distingue un dibujo de otro sin contar la hora de la previsión.
String _look(String stamp) =>
    stamp.replaceFirst(_firstMark, '').replaceFirst(RegExp(r'_\d+_'), '_');

/// Empieza así el sello de un índice con solo las imágenes de ahora.
const _firstMark = 'ahora_';

/// Si [index] trae la imagen de la hora [now], con el aspecto de [stamp].
bool _shows(
  Directory folder,
  Map<dynamic, dynamic> index,
  String stamp,
  DateTime now,
) {
  if (_look(index['stamp'] as String) != _look(stamp)) return false;
  for (final h in (index['hours'] as List).cast<Map<dynamic, dynamic>>()) {
    if (!_near(h['time'] as int, now)) continue;
    final images = (h['images'] as Map).values;
    return images.isNotEmpty &&
        images.every((n) {
          final file = File('${folder.path}/$n');
          return file.existsSync() && file.lengthSync() > 0;
        });
  }
  return false;
}

/// La hora que empieza en [time] es la de [now] o la siguiente, por si cambia entretanto.
bool _near(int time, DateTime now) {
  final to = time - now.millisecondsSinceEpoch;
  return to.abs() < Duration.millisecondsPerHour;
}

/// Escribe las imágenes y, al final, el índice que las hace visibles. Con [now], solo las de
/// esa hora y la siguiente, y nada si ya se ve una igual. `true` si ha cambiado algo.
bool renderWidgetFiles(
  Forecast f,
  Directory folder, [
  Units units = const Units(),
  bool festive = true,
  LandscapeChoice landscape = LandscapeChoice.auto,
  DateTime? now,
]) {
  folder.createSync(recursive: true);
  final index = File('${folder.path}/index.json');
  final exact = widgetSizes(folder), wall = wallSize(folder);
  final gifts = petGifts(folder);
  final design = wall == null ? null : wallDesign(folder);
  // Si el índice actual ya es de esta previsión, no hay nada que hacer.
  final stamp =
      '${_version}_${f.fetchedAt.millisecondsSinceEpoch}_'
      '${f.place.lat}_${f.place.lon}_${_hash(f.place.name)}_'
      '${units.temperature.name}_${festive ? 1 : 0}${lcd ? 'g' : ''}_${gifts}_'
      '${_landId(landscapeOf(f, landscape, f.fetchedAt))}_'
      '${[...exact, ?wall].map((s) => '${s.$1}x${s.$2}').join('-')}'
      '${design == null ? '' : '_${_hash('${designToJson(design)}')}'}';
  // Un widget puede estar dibujándose con el índice de antes: sus imágenes duran una vuelta más.
  var before = const <String>{};
  try {
    final old = jsonDecode(index.readAsStringSync()) as Map;
    if (now != null && _shows(folder, old, stamp, now)) return false;
    if (old['stamp'] == stamp && _complete(folder, old)) return false;
    before = _imagesOf(old);
  } catch (_) {
    // Primera vez o archivo dañado: se genera.
  }
  final city = CityTime(f.place.timezone);
  final engines = <SceneSize, SceneEngine>{};
  SceneEngine? walls;
  final hours = <Map<String, Object>>[], used = <String>{'index.json'};
  final from = f.fetchedAt.subtract(const Duration(hours: 1));
  for (final day in f.days) {
    final feast = festive ? feastAt(city, f.place, day) : null;
    for (final slot in city.slots(day.date, f.hours)) {
      final p = slot.point;
      if (p == null || !slot.timeUtc.isAfter(from)) continue;
      final scene = sceneFor(
        city,
        f.place,
        day,
        slot,
        feast: feast,
        land: landscapeOf(f, landscape, day.date),
      );
      final state = SceneState()..advance(scene, snap: true);
      final middle = scene.hour + .5;
      final dark = middle < scene.sunrise || middle > scene.sunset;
      final colors = SceneColors(ScenePalette.forState(state));
      final time = slot.timeUtc.millisecondsSinceEpoch;
      final images = <String, String>{};
      final drawn = now == null || _near(time, now);
      for (final size in {
        if (drawn) ...{
          ...exact,
          if (hours.length < _defaultHours) ...defaultWidgetSizes,
          // Sin medidas aún, uno solo para los días siguientes.
          if (exact.isEmpty) defaultWidgetSizes.last,
        },
      }) {
        final engine = engines[size] ??= SceneEngine(size.$1, size.$2);
        engine.render(state, 4);
        final id = '${size.$1}x${size.$2}', name = '${stamp}_${time}_$id.png';
        _save(
          '${folder.path}/$name',
          encodeIndexedPng(engine.pixels, engine.width, engine.height, colors),
        );
        used.add(name);
        images[id] = name;
      }
      final wide = drawn && wall != null && hours.length < _wallHours
          ? '${stamp}_${time}_wall.png'
          : null;
      List<int>? detail;
      if (wide != null) {
        final engine = walls ??= SceneEngine(wall!.$1, wallpaperRows(wall.$2));
        // Los colores son los mismos: no dependen del paisaje.
        final shown = design == null
            ? state
            : (SceneState()..advance(
                designedScene(scene, f, day.date, design),
                snap: true,
              ));
        // Quieta, pero con todo lo que se ve en la aplicación.
        engine.render(shown, snapshotMoment(shown), play: CatPlay());
        _save(
          '${folder.path}/$wide',
          encodeIndexedPng(
            wallpaperPixels(engine, wall!.$2, colors),
            engine.width,
            wall.$2,
            colors,
          ),
        );
        // De cinco en cinco: sitio en medias celdas, el del punto y su color.
        detail = [
          for (final d in engine.details) ...[
            (d.x * 2).round(),
            (d.y * 2).round(),
            d.dx,
            d.dy,
            d.ink,
          ],
        ];
        used.add(wide);
      }
      // El gato de su propio widget: después de dos días se repiten.
      final pet = drawn && hours.length < _petHours
          ? '${stamp}_${time}_pet.png'
          : null;
      if (pet != null) {
        _save(
          '${folder.path}/$pet',
          encodeIndexedPng(
            petStrip(state, gifts: gifts),
            petSheet.$1,
            petSheet.$2,
            colors,
          ),
        );
        used.add(pet);
      }
      hours.add({
        'pet': ?pet,
        // A estas horas puede pedir algo (`PetWishes.kt`).
        if (pet != null && petAsks(state)) 'asks': true,
        // Y en reposo, un gesto solo de vez en cuando.
        if (pet != null && petCalm(state)) 'calm': true,
        'lure': ?(pet == null ? null : petLure(state)),
        'wall': ?wide,
        if (detail != null && detail.isNotEmpty) 'wallDetail': detail,
        'time': time,
        'hour': slot.hour,
        'temp': units.degrees(p.temp),
        'kind': SkySign.ofHour(p, dark: dark).name,
        // El de la aplicación, que también cambia con el tiempo.
        'icon': WeatherIcon.of(
          p.sky,
          hour: middle,
          sunrise: scene.sunrise,
          sunset: scene.sunset,
        ).name,
        'min': units.degrees(day.min),
        'max': units.degrees(day.max),
        'images': images,
        'colors': [...colors.argb, colors.soft],
      });
    }
  }
  // Con nombre propio: la app y la tarea de fondo pueden estar en ello a la vez.
  final draft =
      File('${index.path}.${DateTime.now().microsecondsSinceEpoch}.tmp')
        ..writeAsStringSync(
          jsonEncode({
            'stamp': now == null ? stamp : '$_firstMark$stamp',
            'unit': units.temperature.letter,
            // Los demás textos los pone el widget, en el idioma del móvil.
            'city': f.place.name,
            // Imágenes por fila y filas de la lámina del gato.
            'petGrid': [petFrames, PetMood.values.length],
            'here': f.place.isHere && f.place.spot == null,
            'staleFrom': f.fetchedAt.add(staleAfter).millisecondsSinceEpoch,
            'hours': hours,
            'icons': namedBitmaps,
            // Los números de la aplicación, en cada alto que puede hacer falta.
            'glyphs': {
              for (var size = 10; size <= 40; size += size < 20 ? 1 : 2)
                '$size': {
                  for (final c in '0123456789-°'.split(''))
                    c: temperatureBitmap(c, size, units.temperature.letter),
                },
            },
          }),
          flush: true,
        );
  draft.renameSync(index.path);
  // Lo que sobre lo borra la vuelta entera, que viene detrás.
  if (now != null) return true;
  // Las recientes pueden ser de la otra, que aún no ha puesto su índice: sin ellas, el
  // widget se quedaba sin paisaje. Se borran la próxima vez.
  final old = DateTime.now().subtract(sparedFor);
  for (final file in folder.listSync().whereType<File>()) {
    final name = file.uri.pathSegments.last;
    if (used.contains(name) || before.contains(name)) continue;
    try {
      if (file.lastModifiedSync().isBefore(old)) file.deleteSync();
    } on FileSystemException {
      // La próxima vez.
    }
  }
  return true;
}

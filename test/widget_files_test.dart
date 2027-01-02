import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cala/scene/pet_strip.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/domain/landscape.dart';
import 'package:cala/domain/feast.dart';
import 'package:cala/domain/forecast.dart';
import 'package:cala/core/units.dart';
import 'package:cala/data/open_meteo_api.dart';
import 'package:cala/data/widget_publisher.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/domain/weather_icon.dart';
import 'package:cala/scene/palettes.dart';
import 'package:cala/scene/scene_colors.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Como si hubiera pasado una hora: las recientes no se borran.
void _age(Directory folder) {
  for (final file in folder.listSync().whereType<File>()) {
    file.setLastModifiedSync(DateTime.now().subtract(const Duration(hours: 1)));
  }
}

void main() {
  testWidgets('el widget recibe una imagen válida por hora', (tester) async {
    final folder = Directory.systemTemp.createTempSync('cala');
    addTearDown(() => folder.deleteSync(recursive: true));
    File('${folder.path}/vieja.png').writeAsStringSync('x');
    _age(folder);
    // La puede estar preparando a la vez la tarea de fondo.
    final other = File('${folder.path}/de_otra.png')..writeAsStringSync('x');
    final now = DateTime.utc(2026, 12, 23, 17, 30);
    final f = OpenMeteoApi.parse(
      File('test/data/open_meteo_madrid.json').readAsStringSync(),
      Place(name: 'Madrid', lat: 40.42, lon: -3.7, timezone: 'Europe/Madrid'),
      now,
    );
    renderWidgetFiles(f, folder);
    final index =
        jsonDecode(File('${folder.path}/index.json').readAsStringSync()) as Map;
    final hours = index['hours'] as List;
    // Desde las 18 de hoy hasta el final del séptimo día.
    expect(hours.length, 6 * 24 + 6);
    expect(hours.first['hour'], 18);
    // El icono de la aplicación distingue la noche.
    final icons = {for (final h in hours) h['icon'] as String};
    expect(WeatherIcon.values.map((i) => i.name), containsAll(icons));
    expect(icons.any((i) => i == 'night' || i.endsWith('Night')), isTrue);
    expect(index['here'], isFalse);
    expect(
      index['staleFrom'],
      now.add(const Duration(hours: 24)).millisecondsSinceEpoch,
    );
    expect(File('${folder.path}/vieja.png').existsSync(), isFalse);
    expect(other.existsSync(), isTrue);
    other.deleteSync();
    // Sin medidas: cuatro formatos el primer día y medio, y uno después.
    expect(folder.listSync().length, 36 * 4 + (hours.length - 36) + 48 + 1);
    expect([for (final h in hours) ?h['pet']], hasLength(48));
    final glyphs = index['glyphs'] as Map;
    for (final size in glyphs.keys) {
      expect((glyphs[size] as Map).keys, hasLength(12));
      expect(((glyphs[size] as Map)['7'] as List).length, int.parse('$size'));
    }

    // Con el widget puesto, una imagen con sus medidas exactas por hora.
    final sizes = File('${folder.path}_sizes.json')
      ..writeAsStringSync('[[236,122],[5,5]]');
    _age(folder);
    addTearDown(sizes.deleteSync);
    Set<String> names() => {
      for (final f in folder.listSync()) f.uri.pathSegments.last,
    };
    final first = names()..remove('index.json');
    renderWidgetFiles(f, folder);
    // Un widget puede estar aún con el índice de antes: sus imágenes duran una vuelta más.
    final second = names();
    expect(second, containsAll(first));
    _age(folder);
    renderWidgetFiles(f, folder, const Units(), false);
    expect(names().intersection(first), isEmpty);
    expect(names(), containsAll(second.difference(first)));
    second.difference(first).where((n) => n != 'index.json').forEach(
      (n) => File('${folder.path}/$n').deleteSync(),
    );
    final exact =
        jsonDecode(File('${folder.path}/index.json').readAsStringSync()) as Map;
    expect(folder.listSync().length, 36 * 4 + hours.length + 48 + 1);
    final images = [for (final h in exact['hours'] as List) h['images'] as Map];
    expect(images.every((i) => i.containsKey('236x122')), isTrue);
    final bytes = File('${folder.path}/${images.last['236x122']}')
        .readAsBytesSync();
    final image = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(bytes);
      return (await codec.getNextFrame()).image;
    });
    expect((image!.width, image.height), (236, 122));
    // Si falta alguna, se rehace aunque el índice sea el mismo.
    final lost = File('${folder.path}/${images.first['236x122']}')..deleteSync();
    renderWidgetFiles(f, folder, const Units(), false);
    expect(lost.existsSync(), isTrue);
    // Vacía, como tras un apagón, es como si faltara.
    lost.writeAsBytesSync(const []);
    renderWidgetFiles(f, folder, const Units(), false);
    expect(lost.lengthSync(), greaterThan(0));
    final total = folder.listSync().whereType<File>().fold(
      0,
      (n, f) => n + f.lengthSync(),
    );
    expect(total, lessThan(4 * 1024 * 1024));
  });

  test('primero se prepara lo que se ve ahora', () {
    final root = Directory.systemTemp.createTempSync('cala');
    addTearDown(() => root.deleteSync(recursive: true));
    final folder = Directory('${root.path}/widget_x');
    File('${folder.path}_sizes.json').writeAsStringSync('[[236,122]]');
    final now = DateTime.utc(2026, 12, 23, 17, 30);
    Forecast at(String name, DateTime fetched) => OpenMeteoApi.parse(
      File('test/data/open_meteo_madrid.json').readAsStringSync(),
      Place(name: name, lat: 40.42, lon: -3.7, timezone: 'Europe/Madrid'),
      fetched,
    );
    bool first(Forecast f, [DateTime? at]) => renderWidgetFiles(
      f,
      folder,
      const Units(),
      true,
      LandscapeChoice.auto,
      at ?? now,
    );
    Map<String, dynamic> index() => jsonDecode(
      File('${folder.path}/index.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final f = at('Madrid', now.subtract(const Duration(minutes: 20)));
    expect(first(f), isTrue);
    final hours = (index()['hours'] as List).cast<Map<String, dynamic>>();
    // Con los datos de todas las horas, pero solo las imágenes de dos.
    expect(hours.length, greaterThan(100));
    final drawn = [for (final h in hours) if ((h['images'] as Map).isNotEmpty) h];
    expect(drawn, hasLength(2));
    expect(
      drawn.every(
        (h) => File(
          '${folder.path}/${(h['images'] as Map)['236x122']}',
        ).existsSync(),
      ),
      isTrue,
    );
    // Ya se ve: no se repite. La vuelta entera sí se hace.
    expect(first(f), isFalse);
    expect(renderWidgetFiles(f, folder), isTrue);
    expect(renderWidgetFiles(f, folder), isFalse);
    // Otra previsión de lo mismo no estropea lo que hay; otra ciudad, sí.
    expect(first(at('Madrid', now)), isFalse);
    expect(index()['stamp'], isNot(startsWith('ahora_')));
    expect(first(at('Lugo', now)), isTrue);
    expect(index()['city'], 'Lugo');
    // Tampoco vale un índice que ya no llega a esta hora.
    expect(first(at('Lugo', now), now.add(const Duration(hours: 3))), isTrue);
  });

  test('la mascota estrena lo que le regalan', () {
    final root = Directory.systemTemp.createTempSync('cala');
    addTearDown(() => root.deleteSync(recursive: true));
    final folder = Directory('${root.path}/widget')..createSync();
    final gifts = File('${root.path}/pet_gifts.json');
    expect(petGifts(folder), 0);
    gifts.writeAsStringSync('2');
    expect(petGifts(folder), 2);
    gifts.writeAsStringSync('99');
    expect(petGifts(folder), PetGift.values.length);
    gifts.writeAsStringSync('nada');
    expect(petGifts(folder), 0);

    // Cada regalo se ve, y ninguno quita lo anterior.
    final s = SceneState()
      ..advance(
        const SceneParams(
          hour: 12,
          sky: SkyKind.cloudy,
          cloud: 90,
          windKmh: 5,
          sunrise: 7,
          sunset: 19,
        ),
        snap: true,
      );
    final sheets = [
      for (var i = 0; i <= PetGift.values.length; i++) petStrip(s, gifts: i),
    ];
    for (var i = 1; i < sheets.length; i++) {
      expect(sheets[i], isNot(orderedEquals(sheets[i - 1])), reason: '$i');
    }
  });

  testWidgets('con el fondo puesto, dos días de imágenes a su medida', (
    tester,
  ) async {
    final folder = Directory.systemTemp.createTempSync('cala');
    addTearDown(() => folder.deleteSync(recursive: true));
    final size = File('${folder.path}_wall.json')
      ..writeAsStringSync('[108,240]');
    addTearDown(size.deleteSync);
    final f = OpenMeteoApi.parse(
      File('test/data/open_meteo_madrid.json').readAsStringSync(),
      Place(name: 'Madrid', lat: 40.42, lon: -3.7, timezone: 'Europe/Madrid'),
      DateTime.utc(2026, 12, 23, 17, 30),
    );
    renderWidgetFiles(f, folder);
    final index =
        jsonDecode(File('${folder.path}/index.json').readAsStringSync()) as Map;
    final walls = [for (final h in index['hours'] as List) ?(h as Map)['wall']];
    expect(walls, hasLength(48));
    final bytes = File('${folder.path}/${walls.first}').readAsBytesSync();
    final image = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(bytes);
      return (await codec.getNextFrame()).image;
    });
    expect((image!.width, image.height), (108, 240));
    final data = (await tester.runAsync(image.toByteData))!;
    // Debajo de Cala, suelo en los dos tonos más oscuros, para los iconos.
    final ground = {
      for (var y = 186; y < 240; y++)
        for (var x = 0; x < 108; x++) data.getUint32((y * 108 + x) * 4),
    };
    expect(ground, hasLength(2));
  });

  test('un paisaje a gusto cambia el fondo y no los widgets', () {
    final root = Directory.systemTemp.createTempSync('cala');
    addTearDown(() => root.deleteSync(recursive: true));
    final folder = Directory('${root.path}/widget');
    File('${folder.path}_wall.json').writeAsStringSync('[108,240]');
    final f = OpenMeteoApi.parse(
      File('test/data/open_meteo_madrid.json').readAsStringSync(),
      Place(name: 'Madrid', lat: 40.42, lon: -3.7, timezone: 'Europe/Madrid'),
      DateTime.utc(2026, 12, 23, 17, 30),
    );
    (Map<dynamic, dynamic>, List<int>, List<int>) draw() {
      renderWidgetFiles(f, folder);
      final index =
          jsonDecode(File('${folder.path}/index.json').readAsStringSync())
              as Map;
      final hour = (index['hours'] as List).first as Map;
      List<int> read(Object? name) =>
          File('${folder.path}/$name').readAsBytesSync();
      return (
        index,
        read(hour['wall']),
        read((hour['images'] as Map).values.first),
      );
    }

    final (index, wall, widget) = draw();
    File('${root.path}/wallpaper.json').writeAsStringSync(
      '{"moving":false,"linked":{"land":"desert","people":null,"season":null}}',
    );
    final (other, otherWall, sameWidget) = draw();
    expect(other['stamp'], isNot(index['stamp']));
    expect(otherWall, isNot(orderedEquals(wall)));
    expect(sameWidget, orderedEquals(widget));
    // Una escena fija no cuenta: esa no sigue el tiempo.
    File('${root.path}/wallpaper.json').writeAsStringSync('{"moving":true}');
    expect(draw().$1['stamp'], index['stamp']);
  });

  testWidgets('publicar genera los archivos y avisa al widget', (tester) async {
    final folder = Directory.systemTemp.createTempSync('cala');
    addTearDown(() => folder.deleteSync(recursive: true));
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('cala/platform'),
      (call) async {
        calls.add([call.method, ?call.arguments].join(' '));
        return null;
      },
    );
    final f = OpenMeteoApi.parse(
      File('test/data/open_meteo_madrid.json').readAsStringSync(),
      Place(name: 'Madrid', lat: 40.42, lon: -3.7, timezone: 'Europe/Madrid'),
      DateTime.utc(2026, 12, 23, 17, 30),
    );
    final publisher = WidgetPublisher(() async => folder);
    await tester.runAsync(() => publisher.publish(f, const Units()));
    expect(File('${folder.path}/widget/index.json').existsSync(), isTrue);
    // La misma previsión no se vuelve a dibujar.
    await tester.runAsync(() => publisher.publish(f, const Units()));
    // Si la app se cierra entre la primera y la última, lo acaba el lado nativo.
    const once = [
      'publishing true',
      // Lo de ahora, y al acabar el resto.
      'updateWidget',
      'updateWidget',
      'publishing false',
    ];
    expect(calls, once);
    // En otra unidad, sí.
    List<dynamic> hours() =>
        (jsonDecode(File('${folder.path}/widget/index.json').readAsStringSync())
                as Map)['hours']
            as List;
    final celsius = hours().first['temp'] as int;
    await tester.runAsync(
      () => publisher.publish(
        f,
        const Units(temperature: TemperatureUnit.fahrenheit),
      ),
    );
    expect(calls, [...once, ...once]);
    expect(hours().first['temp'], closeTo(celsius * 1.8 + 32, 1));
  });

  test('cada icono tiene su alias y sus imágenes', () {
    const main = 'android/app/src/main';
    final manifest = File('$main/AndroidManifest.xml').readAsStringSync();
    final native = File('$main/kotlin/io/github/nesherben/cala/WeatherIcon.kt')
        .readAsStringSync();
    final aliases = RegExp(
      r'<activity-alias\s+android:name="\.(\w+)"[^>]*'
      r'android:enabled="(\w+)"[^>]*android:icon="@mipmap/(\w+)"',
    ).allMatches(manifest).toList();
    expect(aliases, hasLength(WeatherIcon.values.length));
    for (final icon in WeatherIcon.values) {
      final alias = aliases.singleWhere((m) => m[3] == icon.resource);
      final usual = icon == WeatherIcon.dusk;
      // Solo uno activo al instalar, con el nombre que ya tenía la actividad.
      expect(alias[2], '$usual');
      expect(alias[1] == 'MainActivity', usual);
      expect(
        native,
        contains('${usual ? 'USUAL' : '"${icon.name}"'} to "${alias[1]}"'),
      );
      final files = [
        'mipmap-anydpi-v26/${icon.resource}.xml',
        for (final d in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi'])
          'mipmap-$d/${icon.resource}.png',
        for (final layer in ['back', 'front'])
          'drawable-nodpi/${icon.resource}_$layer.png',
        'drawable-nodpi/ic_mono.png',
      ];
      for (final f in files) {
        expect(File('$main/res/$f').existsSync(), isTrue, reason: f);
      }
    }
    expect({
      for (final sky in SkyKind.values)
        for (var hour = 0.0; hour < 24; hour++)
          WeatherIcon.of(sky, hour: hour + .5, sunrise: 7.5, sunset: 18),
    }, hasLength(WeatherIcon.values.length));
  });

  test('contraste de los textos en cualquier hora y cielo', () {
    for (final (sky, aqi) in [
      for (final sky in SkyKind.values) ...[(sky, 20.0), (sky, 150.0)],
    ]) {
      for (var hour = 0.0; hour < 24; hour += .25) {
        final s = SceneState()
          ..advance(
            SceneParams(
              hour: hour,
              sky: sky,
              cloud: 50,
              windKmh: 10,
              sunrise: 7.6,
              sunset: 18.4,
              aqi: aqi,
            ),
            snap: true,
          );
        final c = SceneColors(ScenePalette.forState(s));
        final reason = '${sky.name} a las $hour, aire $aqi';
        expect(
          SceneColors.contrast(c.soft, c.argb[0]),
          greaterThanOrEqualTo(4.5),
          reason: reason,
        );
        expect(
          SceneColors.contrast(c.argb[4], c.argb[0]),
          greaterThanOrEqualTo(4.5),
          reason: reason,
        );
      }
    }
  });

  test('hay imagen en cualquier medida de widget, a cualquier hora', () {
    for (final (w, h) in const [
      (30, 20),
      (245, 22),
      (92, 52),
      (60, 300),
      (600, 20),
    ]) {
      final engine = SceneEngine(w, h);
      for (final kind in LandKind.values) {
        for (final hour in const [13.0, 23.0]) {
          final s = SceneState()
            ..advance(
              SceneParams(
                hour: hour,
                sky: SkyKind.snow,
                cloud: 90,
                windKmh: 30,
                sunrise: 7,
                sunset: 20,
                moonPhase: .45,
                land: Landscape(kind),
                feast: Feast.christmas,
              ),
              snap: true,
            );
          expect(() => engine.render(s, 4), returnsNormally, reason: '$w×$h');
        }
      }
    }
  });
}

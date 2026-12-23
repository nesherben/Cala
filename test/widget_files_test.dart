import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cala/data/open_meteo_api.dart';
import 'package:cala/data/widget_publisher.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/palettes.dart';
import 'package:cala/scene/scene_colors.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('el widget recibe una imagen válida por hora', (tester) async {
    final folder = Directory.systemTemp.createTempSync('cala');
    addTearDown(() => folder.deleteSync(recursive: true));
    File('${folder.path}/vieja.png').writeAsStringSync('x');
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
    expect(index['staleText'], 'Datos del miércoles');
    expect(
      index['staleFrom'],
      now.add(const Duration(hours: 24)).millisecondsSinceEpoch,
    );
    expect(File('${folder.path}/vieja.png').existsSync(), isFalse);
    // Sin medidas: cuatro formatos el primer día y medio, y uno después.
    expect(folder.listSync().length, 36 * 4 + (hours.length - 36) + 1);
    final glyphs = index['glyphs'] as Map;
    for (final size in glyphs.keys) {
      expect((glyphs[size] as Map).keys, hasLength(12));
      expect(((glyphs[size] as Map)['7'] as List).length, int.parse('$size'));
    }

    // Con el widget puesto, una imagen con sus medidas exactas por hora.
    final sizes = File('${folder.path}_sizes.json')
      ..writeAsStringSync('[[236,122],[5,5]]');
    addTearDown(sizes.deleteSync);
    renderWidgetFiles(f, folder);
    final exact =
        jsonDecode(File('${folder.path}/index.json').readAsStringSync()) as Map;
    expect(folder.listSync().length, 36 * 4 + hours.length + 1);
    final images = [for (final h in exact['hours'] as List) h['images'] as Map];
    expect(images.every((i) => i.containsKey('236x122')), isTrue);
    final bytes = File('${folder.path}/${images.last['236x122']}')
        .readAsBytesSync();
    final image = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(bytes);
      return (await codec.getNextFrame()).image;
    });
    expect((image!.width, image.height), (236, 122));
    final total = folder.listSync().whereType<File>().fold(
      0,
      (n, f) => n + f.lengthSync(),
    );
    expect(total, lessThan(4 * 1024 * 1024));
  });

  testWidgets('publicar genera los archivos y avisa al widget', (tester) async {
    final folder = Directory.systemTemp.createTempSync('cala');
    addTearDown(() => folder.deleteSync(recursive: true));
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('cala/platform'),
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    final f = OpenMeteoApi.parse(
      File('test/data/open_meteo_madrid.json').readAsStringSync(),
      Place(name: 'Madrid', lat: 40.42, lon: -3.7, timezone: 'Europe/Madrid'),
      DateTime.utc(2026, 12, 23, 17, 30),
    );
    final publisher = WidgetPublisher(() async => folder);
    await tester.runAsync(() => publisher.publish(f));
    expect(File('${folder.path}/widget/index.json').existsSync(), isTrue);
    // La misma previsión no se vuelve a dibujar.
    await tester.runAsync(() => publisher.publish(f));
    expect(calls, ['updateWidget']);
  });

  test('contraste de los textos en cualquier hora y cielo', () {
    for (final sky in SkyKind.values) {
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
            ),
            snap: true,
          );
        final c = SceneColors(ScenePalette.forState(s));
        final reason = '${sky.name} a las $hour';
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
}

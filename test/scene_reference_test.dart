import 'dart:io';

import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:flutter_test/flutter_test.dart';

/// Compara el motor con las imágenes que genera el propio prototipo
/// (`node tool/make_reference.js`).
void main() {
  for (final (sky, hour, suffix, seconds, temperature) in [
    for (final sky in SkyKind.values)
      for (final hour in [2, 8, 13, 18]) (sky, hour, '', 4.0, 12),
    (SkyKind.storm, 2, '_rayo', 7.1, -8),
    (SkyKind.snow, 2, '_rayo', 7.1, -13),
  ]) {
    final name = '${sky.name}_$hour$suffix';
    test('$name es igual que el prototipo', () {
      final expected = gzip.decode(
        File('test/fixtures/$name.rgb.gz').readAsBytesSync(),
      );
      final engine = SceneEngine(165, 200);
      final state = SceneState()
        ..advance(
          SceneParams(
            hour: hour.toDouble(),
            sky: sky,
            cloud: switch (sky) {
              SkyKind.clear => 5,
              SkyKind.partly => 45,
              SkyKind.fog => 60,
              _ => 95,
            },
            windKmh: sky == SkyKind.storm ? 38 : 12,
            sunrise: 7.6,
            sunset: 18.4,
          ),
          snap: true,
        );
      engine.render(state, seconds, temperature: temperature);
      expect(expected.length, engine.pixels.length * 3);
      var different = 0;
      for (var i = 0; i < engine.pixels.length; i++) {
        final p = engine.pixels[i];
        if ((p & 255) != expected[i * 3] ||
            (p >> 8 & 255) != expected[i * 3 + 1] ||
            (p >> 16 & 255) != expected[i * 3 + 2]) {
          different++;
        }
      }
      // Margen mínimo: JavaScript y Dart pueden redondear distinto el último
      // decimal de seno y potencia.
      expect(different, lessThan(engine.pixels.length ~/ 1000));
      if (different > 0) printOnFailure('$different píxeles distintos');
    });
  }
}

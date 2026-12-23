import 'dart:io';

import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:flutter_test/flutter_test.dart';

/// Compara el motor con las imágenes que genera el propio prototipo
/// (`node tool/make_reference.js`).
void main() {
  for (final sky in SkyKind.values) {
    for (final hour in [2, 8, 13, 18]) {
      test('${sky.name} a las $hour h es igual que el prototipo', () {
        final expected = gzip.decode(
          File('test/fixtures/${sky.name}_$hour.rgb.gz').readAsBytesSync(),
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
        engine.render(state, 4);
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
}

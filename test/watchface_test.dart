import 'dart:io';
import 'dart:math' as math;

import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/scenery.dart';
import 'package:cala/scene/painters/land_painter.dart';
import 'package:cala/scene/tone_buffer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const res = 'watchface/src/main/res';

  test('en redondo, el círculo no corta el faro', () {
    final b = ToneBuffer(150, 150, round: true);
    final x = lighthouseX(b), top = lampY(b, Scenery().noise);
    // Hasta lo alto de la cúpula.
    final far = math.sqrt(
      math.pow(x + 5 * b.unit - 75, 2) + math.pow(top - 7.5 * b.unit - 75, 2),
    );
    expect(far, lessThan(75));
  });

  test('la esfera nombra todas sus imágenes y no sobra ninguna', () {
    final xml = File('$res/raw/watchface.xml').readAsStringSync();
    final used = {
      for (final m in RegExp('resource="([a-z0-9_]+)"').allMatches(xml)) m[1]!,
    };
    final files = {
      for (final f in Directory('$res/drawable-nodpi').listSync())
        f.uri.pathSegments.last.replaceAll('.png', ''),
    }..remove('preview');
    expect(used, files);
    for (final sky in SkyKind.values) {
      expect(used, contains('scene_${sky.name}_noon'));
    }
  });
}

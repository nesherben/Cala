import 'dart:io';
import 'dart:math' as math;

import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/scenery.dart';
import 'package:cala/scene/painters/land_painter.dart';
import 'package:cala/scene/tone_buffer.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/make_watchface.dart' show landscapes;

void main() {
  const res = 'watchface/src/main/res';

  test('en redondo, el círculo no corta el faro', () {
    final b = ToneBuffer(150, 92, round: true);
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
      for (final m in RegExp('(?:resource|icon)="([a-z0-9_]+)"').allMatches(xml)) m[1]!,
    };
    final files = {
      for (final f in Directory('$res/drawable-nodpi').listSync())
        f.uri.pathSegments.last.replaceAll('.png', ''),
    }..remove('preview');
    // Las escenas no se guardan en git: se comparan solo si están generadas.
    bool scene(String name) => name.startsWith('scene_');
    if (files.any(scene)) {
      expect(used, files);
    } else {
      expect(used.where((n) => !scene(n)).toSet(), files);
    }
    for (final land in landscapes.keys) {
      expect(used, contains('land_${land.name}'));
      expect(used, contains('ambient_${land.name}'));
      for (final sky in SkyKind.values) {
        expect(used, contains('scene_${land.name}_${sky.name}_noon'));
      }
    }
  });

  test('los paisajes de la esfera tienen nombre en los dos idiomas', () {
    for (final values in ['values', 'values-es']) {
      final names = File('$res/$values/strings.xml').readAsStringSync();
      for (final land in landscapes.keys) {
        expect(names, contains('name="land_${land.name}"'));
      }
    }
  });
}

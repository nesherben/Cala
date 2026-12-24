import 'dart:math' as math;

import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/painters/orb_painter.dart';
import 'package:cala/scene/painters/digit_painter.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:cala/scene/tone_buffer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Solo el astro, sobre un cielo negro.
  double brightest(double hour, SkyKind sky, double cloud) {
    final b = ToneBuffer(165, 220);
    final s = SceneState()
      ..advance(
        SceneParams(
          hour: hour,
          sky: sky,
          cloud: cloud,
          windKmh: 5,
          sunrise: 7.5,
          sunset: 18.5,
        ),
        snap: true,
      );
    paintOrb(b, s, orbGlow(b, s)!);
    return b.tones.reduce(math.max);
  }

  test('cubierto del todo no se ve el disco, ni de día ni de noche', () {
    for (final hour in [13.0, 0.0]) {
      expect(brightest(hour, SkyKind.partly, 60), 1);
      for (final cloud in [85.0, 95.0, 100.0]) {
        expect(brightest(hour, SkyKind.cloudy, cloud), inExclusiveRange(0, .5));
      }
    }
  });

  test('la temperatura empieza donde se le diga', () {
    int first(int left) {
      final b = ToneBuffer(165, 220)..tones.fillRange(0, 165 * 220, .5);
      paintTemperature(b, 8, top: 40, left: left, size: 30);
      return [
        for (var i = 0; i < b.tones.length; i++)
          if (b.tones[i] == 1) i % 165,
      ].reduce(math.min);
    }

    expect(first(9) - first(7), 2);
  });
}

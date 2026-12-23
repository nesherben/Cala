import 'dart:math' as math;

import '../noise.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';

/// Capa 1: degradado del cielo, con más ruido cuantas más nubes.
void paintSky(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  final night = s.night, w = b.width;
  final drift = seconds + s.run(seconds) / 12;
  final strength = s.cloud * .6, darken = s.cloud * .05;
  for (var y = 0; y < b.horizon; y++) {
    final g = y / b.horizon;
    final base = lerp(
      lerp(.3, .72, math.pow(g, 1.3).toDouble()),
      lerp(.06, .42, math.pow(g, 1.8).toDouble()),
      night,
    );
    final row = y * w;
    for (var x = 0; x < w; x++) {
      final m = (noise.at((x + drift).toInt(), y * 2) - .5) * strength;
      b.tones[row + x] = (base + m - darken).clamp(0.0, .9);
    }
  }
}

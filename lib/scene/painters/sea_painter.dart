import '../noise.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';
import 'orb_painter.dart';

/// Capa 7: mar en movimiento y reflejo del astro.
void paintSea(
  ToneBuffer b,
  SceneState s,
  Noise noise,
  double seconds,
  Glow? glow,
) {
  final w = b.width, h = b.height, hy = b.horizon;
  final deep = lerp(.56, .2, s.night) * (1 - s.rain * .2);
  final t2 = (seconds * 2).toInt();
  for (var y = hy; y < h; y++) {
    final g = (y - hy) / (h - hy);
    // Las filas pares e impares corren en sentidos opuestos.
    final o = seconds * (2 + g * 5) * (y.isOdd ? 1 : -1);
    final base = lerp(deep, .16, g), swell = .75 * (.5 + g * .5);
    final row = y * w;
    for (var x = 0; x < w; x++) {
      final n = noise.at((x * (1.6 - g) + o).toInt(), y * 5 + t2);
      b.tones[row + x] = (base + (n - .5) * swell).clamp(0.0, 1.0);
    }
  }
  if (glow == null) return;
  final t6 = seconds * 6, t4 = (seconds * 4).toInt();
  for (var y = hy; y < h - 8; y++) {
    final half = w * (.03 + (y - hy) / (h - hy) * .09);
    for (var x = (-half).toInt(); x < half; x++) {
      if (noise.at((x * 3 + t6).toInt(), y * 7 + t4) >
          .47 + x.abs() / half * .12) {
        b.add((glow.x + x).toInt(), y, .55 * glow.strength);
      }
    }
  }
}

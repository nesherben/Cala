import 'dart:math' as math;

import '../noise.dart';
import '../scene_params.dart';
import '../scenery.dart';
import '../tone_buffer.dart';

/// Capa 2: estrellas, solo de noche y con pocas nubes.
void paintStars(ToneBuffer b, SceneState s, List<Star> stars, double seconds) {
  if (s.night <= .3 || s.cloud >= .8) return;
  for (final star in stars) {
    if (star.z > s.cloud && math.sin(seconds * 1.5 + star.z * 40) > -.7) {
      b.put(star.x * b.width, star.y * b.horizon * .8, star.z > .75 ? 1 : .72);
    }
  }
}

/// Capa 4: montes lejanos.
void paintHills(ToneBuffer b, SceneState s, Noise noise) {
  final base = lerp(.5, .24, s.night), hy = b.horizon;
  for (var x = 0; x < b.width; x++) {
    final m =
        b.height * .05 +
        noise.at(x, 40) * b.height * .13 * (1 - x / b.width * .5);
    for (var y = (hy - m).toInt(); y < hy; y++) {
      b.put(x, y, base + noise.at(x * 2, y * 3) * .12);
    }
  }
}

/// Capa 5: hasta nueve nubes, más rápidas con viento.
void paintClouds(
  ToneBuffer b,
  SceneState s,
  List<Cloud> clouds,
  double seconds,
) {
  final count = math.min(clouds.length, (s.cloud * clouds.length + .6).round());
  final light = lerp(lerp(.95, .66, s.rain), .5, s.night * .8);
  final run = s.run(seconds);
  final span = b.width + 80, hy = b.horizon;
  for (final c in clouds.take(count)) {
    final cx = (c.x * span + (seconds * .6 + run / 14) * c.scale) % span - 40;
    final cy = c.y * hy * .6 + 30;
    for (final p in c.puffs) {
      final r = p.r * c.scale, from = (-r).toInt();
      for (var y = from; y <= r * .5; y++) {
        final py = cy + p.y * c.scale + y;
        if (py >= hy - 6) continue;
        for (var x = from; x <= r; x++) {
          if (x * x + y * y < r * r) {
            b.put(cx + p.x * c.scale + x, py, light - (y + r) / r * .2);
          }
        }
      }
    }
  }
}

/// Capa 6: un rayo cada 7 s aproximadamente, sin destello de pantalla.
void paintLightning(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  if (s.storm <= .5 || seconds % 7 >= .22) return;
  var x = b.width * (.2 + ((seconds / 7).toInt() * .37) % .3);
  final t = seconds.toInt();
  for (var y = (b.horizon * .35).toInt(); y < b.horizon; y++) {
    x += noise.at(y * 9, t) > .5 ? 1 : -1;
    b.put(x, y, 1);
    b.put(x + 1, y, 1);
  }
}

/// Capa 12: niebla sobre todo lo anterior.
void paintFog(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  if (s.fog <= .02) return;
  final hy = b.horizon, h = b.height, w = b.width;
  final drift = seconds * 3;
  for (var y = (hy * .35).toInt(); y < h; y++) {
    final a =
        smoothstep(hy * .35, hy * .9, y.toDouble()) *
        (1 - smoothstep(hy + 8, h.toDouble(), y.toDouble()) * .6) *
        s.fog;
    for (var x = 0; x < w; x++) {
      final p = y * w + x;
      final n = noise.at((x + drift).toInt(), y * 3);
      b.tones[p] = lerp(b.tones[p], .72, (a * (.35 + n * .95)).clamp(0.0, .92));
    }
  }
}

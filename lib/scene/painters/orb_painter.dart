import 'dart:math' as math;

import '../scene_params.dart';
import '../tone_buffer.dart';

/// Dónde está el astro y cuánto brilla, para su reflejo en el mar.
typedef Glow = ({double x, double strength});

/// Capa 3: sol o luna. Devuelve `null` si no hay ninguno en el cielo.
Glow? paintOrb(ToneBuffer b, SceneState s) {
  final h = s.hour, sr = s.sunrise, ss = s.sunset;
  Glow? glow;
  if (h > sr - .6 && h < ss + .6) {
    final q = ((h - sr) / (ss - sr)).clamp(0.0, 1.0);
    glow = _orb(b, s, q, b.width * .062, moon: false);
  }
  if (h < sr - .4 || h > ss + .4) {
    final q = ((h > 12 ? h - ss : h + 24 - ss) / (24 - ss + sr)).clamp(
      0.0,
      1.0,
    );
    glow = _orb(b, s, q, b.width * .05, moon: true);
  }
  return glow;
}

Glow _orb(
  ToneBuffer b,
  SceneState s,
  double q,
  double r, {
  required bool moon,
}) {
  final ox = lerp(b.width * .06, b.width * .94, q);
  final oy = b.horizon + 4 - math.sin(q * math.pi) * b.horizon * .72;
  final halo = r * 3.2;
  final veiled = s.rain + s.snow + s.fog > .3;
  final dim = 1 - s.cloud * .55 * (veiled ? 1.5 : .4);
  final bright = moon ? .16 : .3, hidden = s.cover > .5;
  final from = (-halo).toInt();
  for (var y = from; y < halo; y++) {
    final py = (oy + y).toInt();
    if (py >= b.horizon) continue;
    for (var x = from; x < halo; x++) {
      final d = math.sqrt(x * x + y * y);
      final px = (ox + x).toInt();
      if (d < r && hidden) {
        // Solo un claro donde estaría, tan luminoso como el borde del halo.
        b.add(px, py, bright * dim);
      } else if (d < r) {
        // La luna lleva un bocado para que se vea menguante.
        final bite =
            moon && math.sqrt((x - 4) * (x - 4) + (y + 2) * (y + 2)) < r * .85;
        if (dim > .45 && !bite) b.put(px, py, 1);
      } else if (d < halo) {
        b.add(px, py, (1 - (d - r) / (halo - r)) * bright * dim);
      }
    }
  }
  return (x: ox, strength: dim * lerp(1, .4, s.cover));
}

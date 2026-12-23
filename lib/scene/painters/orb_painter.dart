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
  final phase = moon ? s.moonPhase : null;
  // La luna real sale tras el pueblo: a la izquierda la taparía la temperatura.
  final ox = phase == null
      ? lerp(b.width * .06, b.width * .94, q)
      : lerp(b.width * .5, b.width * .8, q);
  final oy = b.horizon + 4 - math.sin(q * math.pi) * b.horizon * .72;
  final halo = r * 3.2;
  final veiled = s.rain + s.snow + s.fog > .3;
  final dim = 1 - s.cloud * .55 * (veiled ? 1.5 : .4);
  final light = phase == null ? 1.0 : _light(phase);
  final bright = !moon
      ? .3
      : phase == null
      ? .16
      : .04 + .14 * light;
  final hidden = s.cover > .5;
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
      } else if (d < r && phase != null) {
        if (dim > .45) b.put(px, py, _moonTone(x, y, r, phase, light));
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
  return (x: ox, strength: dim * lerp(1, .4, s.cover) * (.25 + .75 * light));
}

/// Parte iluminada, de 0 a 1.
double _light(double phase) => (1 - math.cos(2 * math.pi * phase)) / 2;

/// Tono de un punto de la luna en su fase. La parte oscura tapa las estrellas.
double _moonTone(int x, int y, double r, double phase, double light) {
  if (light < .03) return .25;
  if (light <= .97) {
    final side = phase < .5 ? x : -x;
    // Inclinada como la del prototipo, y más derecha cuanto más llena.
    final tilt = .46 * math.min(1, (1 - light) * 1.6);
    final u = side * math.cos(tilt) + y * math.sin(tilt);
    final v = y * math.cos(tilt) - side * math.sin(tilt);
    final half = math.sqrt(math.max(0, r * r - v * v));
    // Un mínimo de luz evita un filo roto de un píxel.
    if (u <= half * (1 - 2 * math.max(light, .14))) return .25;
  }
  return light > .3 && _seas.contains((x, y)) ? .78 : 1;
}

/// Las manchas de la luna.
const _seas = {
  (-3, -3), (-2, -3), (-3, -2), (-2, -2), (-1, -2), //
  (2, -4), (3, -4), (3, -3), (-4, 2), (-3, 3),
  (1, 1), (2, 1), (1, 2), (2, 2), (3, 2),
};

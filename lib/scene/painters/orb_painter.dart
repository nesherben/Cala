import 'dart:math' as math;

import '../scene_params.dart';
import '../tone_buffer.dart';

/// Dónde está el astro y cuánto brilla, para la luz del paisaje y su reflejo.
/// [up] va de 0, escondido tras el horizonte, a 1.
typedef Glow = ({double x, double y, double strength, double up, bool moon});

/// Posición y brillo del sol o la luna; `null` si no hay ninguno en el cielo.
Glow? orbGlow(ToneBuffer b, SceneState s) {
  final h = s.hour, sr = s.sunrise, ss = s.sunset;
  final moon = h < sr - .5 || h > ss + .5;
  final q = moon
      ? ((h > 12 ? h - ss : h + 24 - ss) / (24 - ss + sr)).clamp(0.0, 1.0)
      : ((h - sr) / (ss - sr)).clamp(0.0, 1.0);
  // En el widget, y la luna siempre, sale a la derecha de los números.
  final wide = b.unit < .75;
  final x = switch ((moon, wide)) {
    // En la esfera, más allá: a la izquierda están los grados.
    (true, true) => b.round ? lerp(.68, .78, q) : lerp(.58, .74, q),
    (true, false) => lerp(.5, .78, q),
    (false, true) => lerp(.62, .8, q),
    (false, false) => lerp(.08, .92, q),
  };
  // Al ponerse sigue bajando hasta esconderse, y se lleva su luz: así el relevo
  // entre el sol y la luna no se nota.
  final down = moon
      ? 1 - math.min(_since(h, ss + .5), _since(sr - .5, h)) / .5
      : math.max(sr - h, h - ss) / .5;
  final out = down.clamp(0.0, 1.0);
  final y =
      b.horizon +
      3 -
      math.pow(math.sin(q * math.pi), wide ? .55 : 1) *
          b.horizon *
          (wide ? .84 : .74) +
      out * (wide ? 10 : 22) * math.max(.42, b.unit);
  final light = moon ? _light(s.moonPhase) : 1.0;
  return (
    x: x * b.span,
    y: y,
    strength: _dim(s) * lerp(1, .35, s.cover) * (.25 + .75 * light) * (1 - out),
    up: 1 - out,
    moon: moon,
  );
}

/// Por qué lado le da la luz a lo que está en la columna [x]: −1 por la izquierda, 1
/// por la derecha y 0 desde arriba o sin luz directa. La forma de las cosas no cambia
/// nunca, solo cuánto se aclara cada cara.
double sideLight(ToneBuffer b, double lightX, double power, double x) =>
    ((lightX - x) / (b.span * .4)).clamp(-1.0, 1.0) * power;

/// Fuerza de la luz directa, de 0 a 1.
double lightPower(Glow? g) =>
    g == null ? 0 : smoothstep(.3, .85, g.strength) * smoothstep(0, .8, g.up);

/// Capa 3: sol o luna con su halo.
void paintOrb(ToneBuffer b, SceneState s, Glow g) {
  final r = (g.moon ? 14.5 : 17) * math.max(.42, b.unit);
  final halo = r * (g.moon ? 3.6 : 4.4);
  final dim = _dim(s);
  final light = g.moon ? _light(s.moonPhase) : 1.0;
  final bright = (g.moon ? .06 + .27 * light : .36) * dim * g.up;
  // Tapado queda solo un claro, tan luminoso como el borde del halo.
  final seen = smoothstep(.3, .78, dim) * (1 - smoothstep(0, 1, s.cover));
  final tones = b.tones, w = b.width;
  final y0 = math.max(0, (g.y - halo).floor());
  final y1 = math.min(b.horizon, (g.y + halo).ceil());
  final x0 = math.max(0, (g.x - halo).floor());
  final x1 = math.min(b.width, (g.x + halo).ceil());
  for (var py = y0; py < y1; py++) {
    for (var px = x0; px < x1; px++) {
      final x = px + .5 - g.x, y = py + .5 - g.y;
      final d = math.sqrt(x * x + y * y);
      if (d >= halo) continue;
      final fall = d < r ? 1.0 : 1 - (d - r) / (halo - r);
      final p = py * w + px, tone = tones[p] + fall * fall * bright;
      tones[p] = tone > 1 ? 1 : tone;
      if (d < r && seen > 0) {
        final disc = g.moon ? _moonTone(x / r, y / r, s.moonPhase, light) : 1.0;
        tones[p] = lerp(tones[p], disc, seen);
      }
    }
  }
}

/// Horas desde [b] hasta [a], dando la vuelta a medianoche.
double _since(double a, double b) => (a - b) % 24;

/// Lo que dejan pasar las nubes: menos si además llueve, nieva o hay niebla.
double _dim(SceneState s) {
  final wet = smoothstep(.1, .5, s.rain + s.snow + s.fog);
  return 1 - s.cloud * .55 * lerp(.4, 1.5, wet);
}

/// Parte iluminada, de 0 a 1.
double _light(double phase) => (1 - math.cos(2 * math.pi * phase)) / 2;

/// Tono de un punto de la luna, con el radio en 1. La parte oscura tapa las
/// estrellas.
double _moonTone(double x, double y, double phase, double light) {
  const dark = .2;
  if (light < .03) return dark;
  if (light <= .97) {
    final side = phase < .5 ? x : -x;
    // Algo inclinada, y más derecha cuanto más llena.
    final tilt = .46 * math.min(1, (1 - light) * 1.6);
    final u = side * math.cos(tilt) + y * math.sin(tilt);
    final v = y * math.cos(tilt) - side * math.sin(tilt);
    final half = math.sqrt(math.max(0, 1 - v * v));
    // Un mínimo de luz evita un filo roto de un píxel.
    if (u <= half * (1 - 2 * math.max(light, .12))) return dark;
  }
  for (final (cx, cy, r) in _seas) {
    final dx = x - cx, dy = y - cy, d = dx * dx + dy * dy;
    if (d < r * r) return d > r * r * .6 && dx + dy < 0 ? .72 : .84;
  }
  return 1;
}

/// Mares y cráteres de la luna.
const _seas = [
  (-.3, -.34, .34),
  (.36, -.4, .16),
  (.34, .3, .28),
  (-.42, .38, .15),
];

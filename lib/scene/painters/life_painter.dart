import 'dart:math' as math;

import '../../domain/landscape.dart';
import '../noise.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';
import 'front_painter.dart';
import 'land_plan.dart';

/// En el widget pequeño estos detalles serían ruido.
bool _tiny(ToneBuffer b) => b.unit < .75;

/// Mezcla [tone] con lo que ya hay, según [a].
void _mix(ToneBuffer b, num px, num py, double tone, double a) {
  final x = px.floor(), y = py.floor();
  if (x < 0 || x >= b.width || y < 0 || y >= b.height) return;
  final p = y * b.width + x;
  b.tones[p] = lerp(b.tones[p], tone, a.clamp(0.0, 1.0));
}

/// Humo de las chimeneas con frío. Solo aclara: nunca tapa el sol.
void paintSmoke(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  final k = b.unit;
  if (s.chill < .02 || _tiny(b) || b.span < 200 * k) return;
  final tone = lerp(.96, .62, s.night), force = windForce(s.wind);
  final houses = housesOf(b.land).where((h) => hasChimney(h.$1.$5)).take(4);
  for (final (i, (house, _)) in houses.indexed) {
    final (at, drop, w, _, _) = house;
    final (dx, up) = chimneyOf(house);
    final x0 = at * b.span + dx * k;
    final y0 = ground(b, noise, at * b.span + w * k / 2) + (drop - up) * k;
    for (var q = 0; q < 9; q++) {
      final age = (q / 9 + seconds * .11 + i * .37) % 1;
      final r = (.9 + age * 2.6) * k;
      final x =
          x0 +
          age * age * (6 + 22 * force) * s.blow * k +
          math.sin(age * 7 - seconds + i) * age * 1.5 * k;
      final y = y0 - age * (21 - 9 * force) * k;
      final a = s.chill * .95 * (1 - age * age) * smoothstep(0, .1, age);
      for (var dy = -r; dy <= r; dy++) {
        for (var dx = -r; dx <= r; dx++) {
          final px = (x + dx).floor(), py = (y + dy).floor();
          final d = (dx * dx + dy * dy) / (r * r);
          if (d > 1 || px < 0 || px >= b.width || py < 0) continue;
          if (b.tones[py * b.width + px] < tone) {
            _mix(b, px, py, tone, a * (1 - d * .6));
          }
        }
      }
    }
  }
}

/// Torrenteras: el agua cae por el acantilado, más ancha cuantos más mm.
void paintTorrents(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  final k = b.unit, hy = b.horizon;
  if (s.torrent < .02 || _tiny(b) || b.land.kind != LandKind.cove) return;
  final white = lerp(1, .72, s.night), body = lerp(.7, .42, s.night);
  for (final (i, at) in const [.662, .745, .9].indexed) {
    final x0 = at * b.span, half = (.5 + s.torrent * (1 + i * .35)) * k;
    // Por debajo de las casas.
    final top = ground(b, noise, x0) + 18 * k;
    for (var y = top; y < hy + 3 * k; y++) {
      final bend = (noise.soft(y * 1.3 / k, 50.0 * i) - .5) * 7 * k;
      final wide = half * (.6 + .6 * (y - top) / (hy - top));
      for (var x = -wide; x <= wide; x++) {
        final n = noise.soft((x + x0) * 14 / k, y * 3 / k - seconds * 60);
        _mix(b, x0 + bend + x, y, n > .55 ? white : body, s.torrent * 1.4);
      }
    }
    // Salpicadura al llegar al mar.
    final foot = x0 + (noise.soft(hy * 1.3 / k, 50.0 * i) - .5) * 7 * k;
    for (var q = 0; q < 7; q++) {
      final t = (seconds * 1.7 + q * .37) % 1;
      _mix(
        b,
        foot + (q - 3) * (1 + t) * 1.6 * k,
        hy + 2 * k - math.sin(t * math.pi) * 5 * k,
        white,
        s.torrent,
      );
    }
  }
}

/// Barcas de la traíña: salen con mar en calma y más cuanto más oscura la luna.
void paintFishing(ToneBuffer b, SceneState s, double seconds) {
  final k = b.unit;
  if (_tiny(b) || !b.land.coast) return;
  final wet = math.max(math.max(s.rain, s.snow), s.fog);
  final out =
      smoothstep(.6, .95, s.night) *
      (1 - smoothstep(18, 32, s.wind)) *
      (1 - smoothstep(0, .5, wet));
  final dark = (1 + math.cos(2 * math.pi * s.moonPhase)) / 2;
  for (final (i, (at, down)) in const [
    (.35, 5.0),
    (.05, 7.0),
    (.29, 3.0),
  ].indexed) {
    final a = out * smoothstep(i * .28, i * .28 + .25, dark);
    if (a < .02) continue;
    final x = at * b.width, y = b.horizon + down * k;
    final bob = math.sin(seconds * 1.1 + i * 2) > .2 ? 1 : 0;
    for (var dx = -5 * k; dx <= 5 * k; dx++) {
      _mix(b, x + dx, y + bob, .02, a);
      if (dx.abs() < 4 * k) _mix(b, x + dx, y + bob + 1, .02, a);
    }
    // El farol, su resplandor y el reflejo roto por las ondas.
    final lx = x + 2 * k, ly = y + bob - 4 * k, r = 5 * k;
    for (var dy = -r; dy <= r; dy++) {
      for (var dx = -r; dx <= r; dx++) {
        final d = math.sqrt(dx * dx + dy * dy) / r;
        if (d < 1) b.add(lx + dx, ly + dy, a * .4 * (1 - d));
      }
    }
    for (var j = 0; j < 4; j++) {
      _mix(b, lx + j % 2, ly + j ~/ 2, 1, a);
    }
    for (var j = 0.0; j < 14 * k; j++) {
      final wave = math.sin(j * 1.4 + seconds * 2.6 + i);
      if (wave < -.3) continue;
      for (var dx = 0; dx < 3; dx++) {
        _mix(
          b,
          lx + wave * 1.5 + dx - 1,
          y + bob + 3 + j,
          .9,
          a * (1 - j / (14 * k)),
        );
      }
    }
  }
}

/// Sombrilla del embarcadero: se abre según el índice UV. Con adornos de fiesta se pliega.
void paintParasol(ToneBuffer b, SceneState s) {
  final party = (s.feast?.dressesUp ?? false) ? s.dress : 0.0;
  final k = b.unit, open = s.shade * (1 - party);
  if (open < .02 || _tiny(b)) return;
  final a = smoothstep(0, .2, open);
  final x = b.span * .435, deck = b.horizon + 4 * k, top = deck - 15 * k;
  for (var y = top - k; y < deck; y++) {
    _mix(b, x, y, .06, a);
  }
  final half = (1 + 7 * open) * k;
  for (var i = -half; i <= half; i++) {
    final t = i / half, stripe = ((t + 1) * 2.49).floor().isEven;
    final edge = top + (7 - 2 * open) * k;
    for (var y = top + t * t * 4 * k; y < edge; y++) {
      _mix(b, x + i, y, stripe ? 1 : .16, a);
    }
  }
}

/// Manga de viento en un poste del embarcadero: se levanta con las rachas.
void paintWindsock(ToneBuffer b, SceneState s, double seconds) {
  final k = b.unit, g = s.gust;
  if (g < .02 || _tiny(b)) return;
  final a = smoothstep(0, .15, g), length = 14 * k;
  final x = b.span * .41, y = b.horizon - 17 * k;
  for (var j = -3 * k; j < 21 * k; j++) {
    _mix(b, x + 1, y + j, lerp(.06, .4, s.night), a);
  }
  for (var j = 0.0; j < length; j++) {
    final t = j / length;
    final drop = (1 - g) * t * 7 * k;
    final flap = math.sin(seconds * 9 - t * 5) * t * (.6 + g * 1.4) * k;
    final half = (2.1 - t * 1.1) * k;
    final light = (t * 5).floor().isEven;
    for (var i = -half; i <= half; i++) {
      _mix(
        b,
        x + j * (.6 + .4 * g) * s.streamer,
        y + drop + flap + i,
        light ? lerp(1, .85, s.night) : lerp(.05, .4, s.night),
        a,
      );
    }
  }
}

/// Luciérnagas sobre la hierba en las noches templadas, húmedas y sin viento.
void paintFireflies(ToneBuffer b, SceneState s, double seconds) {
  final k = b.unit, many = s.sultry * smoothstep(.7, 1, s.night) * 12;
  if (many < .02 || _tiny(b)) return;
  // Semilla propia: no toca el orden de lo demás.
  final r = SceneRandom(4071);
  for (var i = 0; i < 12; i++) {
    final at = r.next(), up = r.next(), beat = r.next();
    // Se encienden de una en una, a la izquierda del gato.
    final here = (many - i).clamp(0.0, 1.0);
    final glow =
        here *
        smoothstep(.1, .8, math.sin(seconds * (.8 + beat * .7) + beat * 40));
    if (glow <= 0) continue;
    final x =
        b.width * (.03 + at * .57) + math.sin(seconds * .5 + beat * 20) * 5 * k;
    final y =
        b.height -
        (7 + up * 27) * k +
        math.sin(seconds * .8 + beat * 33) * 3 * k;
    _mix(b, x, y, 1, glow);
    for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      b.add(x + dx, y + dy, glow * .5);
    }
  }
}

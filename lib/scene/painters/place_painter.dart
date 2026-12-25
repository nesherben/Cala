import 'dart:math' as math;

import '../../domain/landscape.dart';
import '../noise.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';
import 'atlantic_painter.dart';
import 'country_painter.dart';
import 'front_painter.dart';
import 'orb_painter.dart';

/// Lo que se mueve en cada paisaje, además del velero: una sola cosa. En el widget pequeño sería ruido.
void paintPlace(
  ToneBuffer b,
  SceneState s,
  ToneBuffer land,
  Noise noise,
  double seconds,
) {
  if (b.unit < .4) return;
  switch (b.land.kind) {
    // Aquí basta con el viento.
    case LandKind.cove ||
        LandKind.tropic ||
        LandKind.savanna ||
        LandKind.vineyard ||
        LandKind.steppe:
      return;
    case LandKind.city:
      _beacon(b, s, land, seconds);
      _flag(b, s, seconds);
    case LandKind.desert || LandKind.ice || LandKind.plateau:
      _drift(b, s, land, seconds);
    case LandKind.atlantic:
      _spray(b, s, seconds);
    case LandKind.rice || LandKind.forest:
      _mist(b, s, land, noise, seconds);
    case LandKind.mountain || LandKind.jungle || LandKind.north:
      _cascade(b, s, noise, seconds);
    case LandKind.country || LandKind.canals:
      _sails(b, s, noise, seconds);
  }
}

void _mix(ToneBuffer b, num px, num py, double tone, double a) {
  final x = px.floor(), y = py.floor();
  if (x < 0 || x >= b.width || y < 0 || y >= b.height) return;
  final p = y * b.width + x;
  b.tones[p] = lerp(b.tones[p], tone, a.clamp(0.0, 1.0));
}

/// Aurora en las noches despejadas: una cortina que ondea despacio, detrás de los montes.
void paintAurora(
  ToneBuffer b,
  SceneState s,
  ToneBuffer land,
  Noise noise,
  double seconds,
) {
  final cold = b.land.kind == LandKind.north || b.land.kind == LandKind.ice;
  if (!cold || b.unit < .4) return;
  final a = smoothstep(.6, 1, s.night) * (1 - smoothstep(.3, .75, s.cover));
  if (a < .02) return;
  final k = b.unit, hy = b.horizon;
  // Pasa por detrás de la luna: encima le borraba los cráteres.
  final moon = orbGlow(b, s), disc = 14.5 * math.max(.42, k);
  for (var x = 0; x < b.width; x++) {
    final u = x / k;
    final foot =
        hy * .42 +
        (math.sin(u * .026 + seconds * .09) * 11 +
                math.sin(u * .061 - seconds * .06) * 5) *
            k;
    // Rayos verticales, que se encienden y se apagan.
    final ray = noise.soft(u * 4 + seconds * .5, 310);
    final tall = (20 + ray * 22) * k;
    final glow = a * (.12 + ray * .34) * smoothstep(0, .2, x / b.width);
    for (var y = math.max(0, (foot - tall).floor()); y < foot + 9 * k; y++) {
      if (y >= hy || land.tones[y * b.width + x] >= 0) continue;
      if (moon != null) {
        final dx = x - moon.x, dy = y - moon.y;
        if (dx * dx + dy * dy < disc * disc) continue;
      }
      final up = (foot - y) / tall;
      final fade = up < 0 ? 1 - smoothstep(0, 9 * k, y - foot) : 1 - up;
      b.add(x, y, glow * fade.clamp(0.0, 1.0));
    }
  }
}

/// La primera fila de tierra de la columna [x].
int _skyline(ToneBuffer land, int x) {
  var y = 0;
  while (y < land.horizon && land.tones[y * land.width + x] < 0) {
    y++;
  }
  return y;
}

/// Arena o nieve en polvo que el viento arranca de las crestas y se lleva a ras.
void _drift(ToneBuffer b, SceneState s, ToneBuffer land, double seconds) {
  final a = smoothstep(7, 30, s.wind) * (1 - s.rain) * (1 - s.fog);
  if (a < .02) return;
  final k = b.unit, w = b.width, r = SceneRandom(613);
  final tone = lerp(b.land.kind == LandKind.ice ? 1 : .9, .6, s.night);
  for (var i = 0; i < 46; i++) {
    final at = r.next(), up = r.next(), pace = r.next(), deep = r.next();
    // Va con el viento y vuelve a entrar por el otro lado.
    final x = (at * w + s.drift(seconds) * (1.1 + pace) * k) % w;
    // Ni de la torre ni de la antena.
    if (x > b.span * .83 && x < b.span * .93) continue;
    final top = _skyline(land, x.floor());
    final hop = math.sin(seconds * (1 + pace) + up * 20) * 1.5;
    // Unas saltan de la cresta y otras corren por la ladera.
    final y = deep < .55
        ? top - (up * 3.5 + 1 + hop) * k
        : top + deep * up * (b.horizon - top);
    if (y < 0 || y >= b.horizon) continue;
    final long = (2 + pace * 5) * k * (.6 + a);
    for (var j = 0.0; j < long; j++) {
      _mix(b, x - j * s.blow.sign, y, tone, a * (.75 - j / long * .6));
    }
  }
}

/// Bruma que se arrastra despacio entre los montes de los arrozales.
void _mist(
  ToneBuffer b,
  SceneState s,
  ToneBuffer land,
  Noise noise,
  double seconds,
) {
  final k = b.unit, hy = b.horizon, tone = lerp(.86, .46, s.night);
  // El viento la deshace.
  final a = .8 * (1 - smoothstep(18, 40, s.wind) * .8);
  final drift = s.drift(seconds) * .16;
  for (var x = 0; x < b.span * .47; x++) {
    final u = x / k, edge = 1 - smoothstep(.38, .47, x / b.span);
    for (var y = (hy - 34 * k).floor(); y < hy - 8 * k; y++) {
      if (y < 0 || land.tones[y * b.width + x] < 0) continue;
      final up = (hy - y) / k;
      final band = math.sin((up - 8) / 26 * math.pi);
      final n = noise.soft((u - drift) * 1.8, up * 7 + 500);
      _mix(b, x, y, tone, a * edge * band * smoothstep(.45, .72, n));
    }
  }
}

/// La luz de aviso de lo más alto de la ciudad: late despacio por la noche.
void _beacon(ToneBuffer b, SceneState s, ToneBuffer land, double seconds) {
  final glow =
      smoothstep(.4, .9, s.night) * smoothstep(-.1, .7, math.sin(seconds * 2));
  if (glow < .02 || b.unit < .6) return;
  final p = land.tones.indexWhere((t) => t >= 0);
  if (p < 0) return;
  final x = p % b.width, y = p ~/ b.width;
  _mix(b, x, y, 1, glow);
  for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
    b.add(x + dx, y + dy, glow * .4);
  }
}

/// Rociones al pie de los farallones: más altos con olas y viento.
void _spray(ToneBuffer b, SceneState s, double seconds) {
  final k = b.unit, white = lerp(1, .66, s.night);
  final force = .35 + math.max(s.surf, windForce(s.wind)) * .65;
  final feet = [
    for (final (at, half, _) in atlanticStacks) ...[
      at * b.span - half * k * .8,
      at * b.span + half * k * .8,
    ],
    b.span * .458,
  ];
  for (final (i, x0) in feet.indexed) {
    // Cada ola rompe a su tiempo.
    final beat = (seconds * .32 + i * .39) % 1;
    if (beat > .55) continue;
    final t = beat / .55, rise = math.sin(t * math.pi);
    for (var q = -6; q <= 6; q++) {
      final far = q.abs() / 6;
      final up = rise * (1 - far * far) * (5 + (q * q * 7 % 5)) * force * k;
      final x = x0 + (q * 1.1 + t * 5 * force * s.blow) * k;
      _mix(b, x, b.horizon - up, white, 1 - t * .6);
      _mix(b, x + k * .5, b.horizon - up * .5, white, .8 - t * .6);
      _mix(b, x, b.horizon + 1, white, (1 - t) * .8);
    }
  }
}

/// Bandera en la punta del muelle.
void _flag(ToneBuffer b, SceneState s, double seconds) {
  // En las fiestas, ahí van los adornos.
  final a = 1 - s.dress, k = b.unit;
  if (a < .02 || k < .6) return;
  final x = b.span * .443, y0 = b.horizon - 30 * k;
  final force = windForce(s.wind), pole = lerp(.06, .3, s.night);
  for (var y = y0; y < b.horizon; y++) {
    _mix(b, x, y, pole, a);
  }
  for (var j = 0.0; j < 11 * k; j++) {
    final t = j / (11 * k);
    // Sin viento cuelga pegada al palo.
    final fall = (1 - force) * t * 7 * k;
    final wave =
        math.sin(seconds * (3 + force * 5) - t * 5) * t * (.5 + force) * k;
    for (var v = 0.0; v < 6 * k; v++) {
      final tone = v < 2 * k || v >= 4 * k ? .12 : .96;
      _mix(
        b,
        x + (s.blow < 0 ? -1 : 1) + j * (.45 + .55 * force) * s.streamer,
        y0 + fall + wave + v,
        lerp(tone, tone * .75 + .08, s.night),
        a,
      );
    }
  }
}

/// Cascada de la montaña, del fiordo y del tepuy: un hilo que crece con la lluvia.
void _cascade(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  final k = b.unit, hy = b.horizon;
  if (k < .6) return;
  final x0 = b.span * .17,
          // Del tepuy cae desde arriba.
          top =
          hy -
          (b.land.kind == LandKind.jungle
              ? math.min(58 * k, hy * .52)
              : 30 * k),
      force = .3 + s.torrent * .7;
  for (var y = top; y < hy; y++) {
    final fall = (y - top) / (hy - top);
    final bend = (noise.soft(y * 1.2 / k, 77) - .5) * 5 * k + fall * 4 * k;
    final half = (.5 + force * 1.6 * (.5 + fall)) * k;
    for (var x = -half; x <= half; x++) {
      final n = noise.soft((x + x0) * 14 / k, y * 3 / k - seconds * 50);
      _mix(
        b,
        x0 + bend + x,
        y,
        n > .5 ? lerp(1, .74, s.night) : lerp(.74, .42, s.night),
        .9,
      );
    }
  }
}

/// Las aspas del molino: más deprisa cuanto más viento.
void _sails(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  final k = b.unit;
  final (cx, cy) = millHub(b, noise);
  final long = math.min(17 * k, cy - 2), turn = s.run(seconds) * .045 + .4;
  final cloth = lerp(.96, .6, s.night), wood = lerp(.1, .04, s.night);
  for (var i = 0; i < 4; i++) {
    final a = turn + i * math.pi / 2, dx = math.cos(a), dy = math.sin(a);
    for (var j = 1.0; j < long; j += .5) {
      _mix(b, cx + dx * j, cy + dy * j, wood, 1);
      if (j < 4 * k) continue;
      for (var q = 1.0; q <= 3.4 * k; q += .5) {
        final bar = (j / k).floor() % 4 == 0;
        _mix(
          b,
          cx + dx * j - dy * q,
          cy + dy * j + dx * q,
          bar ? .5 : cloth,
          1,
        );
      }
    }
  }
  for (var j = -k; j <= k; j++) {
    for (var i = -k; i <= k; i++) {
      _mix(b, cx + i, cy + j, wood, 1);
    }
  }
}

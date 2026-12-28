import 'dart:math' as math;

import '../../domain/feast.dart';
import '../noise.dart';
import '../relief_map.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';
import 'orb_painter.dart';
import 'front_painter.dart';
import 'land_painter.dart';
import 'land_plan.dart';

/// Adornos de fiestas y estaciones. Pocos, pequeños y con los cinco colores de siempre;
/// el tiempo manda: con temporal se recogen y con lluvia no hay fuego.

/// En los formatos pequeños solo quedan las luces.
bool _tiny(ToneBuffer b) => b.unit < .6;

void _mix(ToneBuffer b, num px, num py, double tone, double a) {
  final x = px.floor(), y = py.floor();
  if (x < 0 || x >= b.width || y < 0 || y >= b.height) return;
  final p = y * b.width + x;
  b.tones[p] = lerp(b.tones[p], tone, a.clamp(0.0, 1.0));
}

void _box(ToneBuffer b, num x, num y, num w, num h, double tone, double a) {
  final x0 = x.round(), y0 = y.round();
  for (var j = 0; j < math.max(1, h.round()); j++) {
    for (var i = 0; i < math.max(1, w.round()); i++) {
      _mix(b, x0 + i, y0 + j, tone, a);
    }
  }
}

/// Resplandor redondo de una luz.
void _halo(ToneBuffer b, num x, num y, double r, double a) {
  if (a < .02) return;
  for (var j = -r; j <= r; j++) {
    for (var i = -r; i <= r; i++) {
      final d = math.sqrt(i * i + j * j) / r;
      if (d < 1) b.add(x + i, y + j, a * (1 - d) * (1 - d));
    }
  }
}

/// Lo que suma la luz en un punto según hacia dónde mira, como en el mapa de normales del
/// acantilado: [nx] a la derecha y [ny] hacia arriba.
typedef _Shine = double Function(double x, double y, double nx, double ny);

_Shine _shine(ToneBuffer b, SceneState s) {
  final light = landLook(b, s, orbGlow(b, s)).light, span = b.span;
  return (x, y, nx, ny) => relight(light, x, y, nx, ny, span);
}

/// Luz, alrededor de medio, en un punto de una bola, con [u] y [v] de −1 a 1.
double _onBall(double x, double y, double u, double v, _Shine shine) =>
    (.42 +
            math.sqrt(math.max(0, 1 - u * u - v * v)) * .18 +
            shine(x, y, u * .6, -v * .5))
        .clamp(0.0, 1.0);

/// Bola con volumen: [tone] recibe la luz y el sitio, y da el tono para la trama.
void _ball(
  ToneBuffer b,
  double cx,
  double cy,
  double rx,
  double ry,
  _Shine shine,
  double a,
  double Function(double lit, double u, double v) tone,
) {
  for (var y = (cy - ry).floor(); y <= cy + ry; y++) {
    for (var x = (cx - rx).floor(); x <= cx + rx; x++) {
      final u = (x + .5 - cx) / rx, v = (y + .5 - cy) / ry;
      if (u * u + v * v > 1) continue;
      _mix(
        b,
        x,
        y,
        tone(_onBall(x + .5, y + .5, u, v, shine), u, v).clamp(0.0, 1.0),
        a,
      );
    }
  }
}

double _dry(SceneState s) =>
    1 - [s.rain, s.storm, s.snow].reduce(math.max).clamp(0.0, 1.0);

/// Lo que cuelga se quita con rachas fuertes.
double _calm(SceneState s) => 1 - smoothstep(.55, .9, s.gust);

/// Lo que va en el cielo, por detrás de la tierra.
void paintFeastSky(
  ToneBuffer b,
  SceneState s,
  ToneBuffer land,
  double seconds,
) {
  if (s.dress < .02) return;
  final k = b.unit;
  void spark(num x, num y, double tone, double a) {
    final px = x.floor(), py = y.floor();
    if (px < 0 || px >= b.width || py < 0 || py >= b.horizon) return;
    if (land.tones[py * b.width + px] < 0) _mix(b, px, py, tone, a);
  }

  if (s.has(Decor.fireworks)) {
    // De las 21 a medianoche; los de Año Nuevo, hasta las dos.
    final late = smoothstep(20.4, 21, s.hour);
    final early = 1 - smoothstep(1.4, 2, s.hour);
    final when = switch (s.feast) {
      Feast.newYear => early,
      _ => late,
    };
    final a = s.dress * when * smoothstep(.6, .9, s.night) * _dry(s);
    for (var q = 0; q < 3 && a > .02; q++) {
      final t = seconds / 3.6 + q / 3, age = t % 1, turn = t.floor() * 5 + q;
      final at = SceneRandom(turn * 71 + 13)..next();
      final x = (.1 + at.next() * .38) * b.width;
      final y = (.5 + at.next() * .24) * b.horizon;
      if (age < .22) {
        // Sube.
        final up = age / .22;
        spark(x, lerp(b.horizon.toDouble(), y, up), 1, a);
        continue;
      }
      final life = (age - .22) / .78;
      final size = (9 + at.next() * 6) * k * (1 - math.pow(1 - life, 3));
      // El humo se ilumina por dentro.
      final cloud = size * 1.15, fade = a * .34 * (1 - life) * (1 - life);
      for (var j = -cloud; j <= cloud && fade > .01; j++) {
        for (var i = -cloud; i <= cloud; i++) {
          final d = math.sqrt(i * i + j * j) / cloud;
          if (d < 1) spark(x + i, y + j, 1, fade * (1 - d));
        }
      }
      for (var i = 0; i < 14; i++) {
        final angle = i / 14 * 2 * math.pi;
        for (final (far, dim) in const [(1.0, 1.0), (.72, .6), (.45, .35)]) {
          if (dim < 1 && life > .5) continue;
          spark(
            x + math.cos(angle) * size * far,
            y + math.sin(angle) * size * far * .9 + life * life * 7 * k,
            1,
            a * dim * (1 - life * life),
          );
        }
      }
    }
  }
  if (s.has(Decor.shootingStars)) {
    final clear = 1 - math.max(smoothstep(.3, .8, s.cloud), s.fog);
    final a = s.dress * smoothstep(.7, 1, s.night) * clear * _dry(s);
    for (var q = 0; q < 2; q++) {
      final t = seconds / 5 + q * .45, age = t % 1 / .16;
      if (age > 1) continue;
      final at = SceneRandom((t.floor() * 2 + q) * 53 + 7)..next();
      final x = (.35 + at.next() * .6) * b.width - age * 34 * k;
      final y = (.32 + at.next() * .3) * b.horizon + age * 15 * k;
      for (var j = 0.0; j < 22 * k; j++) {
        spark(x + j, y - j * .44, 1, a * (1 - j / (22 * k)));
      }
    }
  }
  if (s.has(Decor.kites)) {
    // Dos cometas sobre el pueblo, con su cola y su hilo hasta los tejados.
    final a = s.dress * _dry(s) * _calm(s), force = windForce(s.wind);
    for (final (i, (at, up)) in const [(.47, .47), (.36, .62)].indexed) {
      final x = at * b.width + math.sin(seconds * .7 + i * 2) * 3 * k;
      final y = up * b.horizon + math.sin(seconds * 1.1 + i) * 2 * k;
      final r = 7.5 * k, base = i.isEven ? .3 : .14;
      final foot = .56 * b.width, low = b.horizon - 8 * k;
      for (var t = 0.0; t < 1; t += .012) {
        final sag = math.sin(t * math.pi) * 7 * k;
        spark(lerp(x, foot, t), lerp(y, low, t) + sag, .2, a * .5);
      }
      for (var j = -r; j <= r; j++) {
        final half = (1 - j.abs() / r) * r * .72;
        for (var q = -half; q <= half; q++) {
          // Cuatro paños: dos claros y dos algo más oscuros.
          final fold = (q > 0) == (j > 0) ? 0.0 : (i.isEven ? .62 : .3);
          spark(
            x + q,
            y + j,
            lerp(base + fold, (base + fold) * .7, s.night),
            a,
          );
        }
      }
      for (var j = 0.0; j < 11 * k; j++) {
        final wave = math.sin(j / k * .8 - seconds * 4) * (1 + force) * k;
        spark(
          x + wave * j / (8 * k),
          y + r + j,
          j % (4 * k) < 1.6 * k ? base : .2,
          a,
        );
      }
    }
  }
  if (s.has(Decor.kings)) {
    // La estrella, con una estela corta.
    final x = b.width * .4, y = b.horizon * .62;
    final a = s.dress * smoothstep(.5, .9, s.night);
    final beat = .8 + math.sin(seconds * 1.7) * .2;
    for (var j = -4 * k; j <= 4 * k; j++) {
      final d = 1 - j.abs() / (4.5 * k);
      spark(x + j, y, 1, a * d * beat);
      spark(x, y + j, 1, a * d * beat);
    }
    for (var j = 0.0; j < 15 * k; j++) {
      spark(x + j, y - j * .5, 1, a * .6 * (1 - j / (15 * k)));
    }
    spark(x - 1, y - 1, 1, a);
  }
}

/// Lo que va en el pueblo, el embarcadero y el mar.
void paintFeastShore(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  if (s.dress < .02) return;
  final k = b.unit, n = s.night, calm = _calm(s), dry = _dry(s);
  final shine = _shine(b, s);
  final hy = b.horizon;
  double base(double at, double w, double drop) =>
      ground(b, noise, at * b.span + w * k / 2) + drop * k;

  if (s.has(Decor.bulbs)) {
    var i = 0;
    for (final ((at, drop, w, h, _), always) in housesOf(b.land)) {
      if (!always && k < .6) continue;
      final y = base(at, w, drop) - (h - 1.4) * k;
      for (var x = 0.0; x <= w; x += 2.6) {
        _bulb(b, s, at * b.span + x * k, y, i++, seconds);
      }
    }
  }
  if (s.has(Decor.tree)) {
    // El ciprés que hay entre las casas.
    final (at, size) = feastTree(b.land);
    final x = at * b.span, y = ground(b, noise, at * b.span) + 2 * k;
    for (var i = 0; i < 7; i++) {
      final t = .24 + i * .1;
      final side = (i.isEven ? 1 : -1) * t * 1.8 * k;
      _bulb(b, s, x + side, y - (1 - t) * size * k, i, seconds);
    }
    final top = y - (size + .8) * k, a = s.dress;
    _box(b, x - k, top, 2 * k + 1, 1, 1, a);
    _box(b, x, top - k, 1, 2 * k + 1, 1, a);
    _halo(b, x, top, 5 * k, a * n * .3);
  }
  if (s.has(Decor.doorLamps)) {
    for (final ((at, drop, w, h, _), always) in housesOf(b.land)) {
      if (!always) continue;
      final x = at * b.span - 1.2 * k, y = base(at, w, drop) - h * .62 * k;
      _box(b, x, y, 1.4 * k, 2 * k, lerp(.98, 1, n), s.dress);
      _box(b, x, y - k, 1.4 * k, 1, .05, s.dress);
      _halo(b, x, y + k, 5 * k, s.dress * n * .34);
    }
  }
  if (s.has(Decor.heart) && !_tiny(b)) {
    // Corazones de humo, de la chimenea de la azotea.
    // Donde no hay ninguna, como en el campo o la aldea, del tejado.
    final near = housesOf(b.land).where((h) => h.$1.$1 < .75);
    final (house, _) = near.lastWhere(
      (h) => hasChimney(h.$1.$5),
      orElse: () => near.last,
    );
    final (at, drop, w, _, _) = house;
    final (dx, up) = chimneyOf(house);
    final x0 = at * b.span + dx * k;
    final y0 = base(at, w, drop) - (up + 1) * k;
    for (var q = 0; q < 2; q++) {
      final t = (seconds / 6 + q / 2) % 1;
      final a = s.dress * smoothstep(0, .15, t) * (1 - smoothstep(.7, 1, t));
      final x = (x0 - 4 + math.sin(t * 6 + q) * 2 * k).round();
      final y = (y0 - t * 24 * k).round();
      for (final (j, row) in _heart.indexed) {
        for (var i = 0; i < row.length; i++) {
          if (row[i] == '.') continue;
          _mix(b, x + i, y + j, row[i] == '#' ? 1.04 - j * .1 : .05, a);
        }
      }
    }
  }
  if (!_tiny(b) && calm > .02) {
    final a = s.dress * calm;
    if (s.has(Decor.lanterns)) {
      _line(b, s, noise, a, seconds, 5, (x, y, i, swing) {
        // De día le da el sol; de noche brilla desde dentro.
        final cx = x + swing, cy = y + 3.6 * k;
        _ball(b, cx, cy, 3.5 * k, 3.6 * k, shine, a, (_, _, _) => .04);
        _ball(b, cx, cy, 2.7 * k, 2.8 * k, shine, a, (lit, u, v) {
          final rib = math.cos(u * 7) * .13;
          final inner = 1.08 - (u * u + v * v) * .78;
          return lerp(.3 + lit * .8, inner, n) + rib;
        });
        _box(b, cx - k, y, 2 * k, 1, .04, a);
        _box(b, cx - .4 * k, cy + 3.2 * k, k, 1.6 * k, lerp(.3, .6, n), a);
        _halo(b, x + swing, y + 3 * k, 7 * k, a * n * .3);
      });
    }
    if (s.has(Decor.bunting)) {
      // Pocos y grandes, claros y oscuros, con su borde para que no se pierdan en el cielo.
      _line(b, s, noise, a, seconds, 4, (x, y, i, swing) {
        final cloth = i.isEven ? 'A' : 'D';
        _sprite(
          b,
          x - 2.5 * k + swing * .4,
          y + 1,
          [
            cloth * 5,
            cloth * 5,
            '.${cloth * 3}.',
            '.${cloth * 3}.',
            '..$cloth..',
            '..$cloth..',
          ],
          shine,
          a,
          dim: lerp(1, .8, n),
        );
      });
    }
    // Farolillos con otra forma, según de dónde sean.
    for (final (decor, rows) in [
      (Decor.fanous, _fanous),
      (Decor.lotus, _lotus),
      (Decor.silkLanterns, _silk),
    ]) {
      if (!s.has(decor)) continue;
      _line(b, s, noise, a, seconds, 3, (x, y, i, swing) {
        final left = x - rows.first.length / 2 * k + swing;
        _sprite(b, left, y + 1, rows, shine, a, glow: n);
        _halo(b, x + swing, y + 4 * k, 8 * k, a * n * .3);
      });
    }
    if (s.has(Decor.carp)) _paintCarp(b, s, seconds, a);
  }
  if (s.has(Decor.bonfire) && dry > .02) {
    _paintBonfire(b, s, noise, seconds, s.dress * dry);
  }
  if (s.has(Decor.afloat)) {
    // Farolillos en el agua, que la corriente mueve muy poco a poco.
    final r = SceneRandom(611);
    for (var i = 0; i < (_tiny(b) ? 4 : 7); i++) {
      final near = r.next(), at = r.next(), late = r.next() * 9;
      final y = hy + (6 + near * near * 48) * k + math.sin(seconds + late) * .6;
      final x =
          (.03 + (at + i * .618) % 1 * .55) * b.width +
          math.sin(seconds * .16 + late) * 5 * k;
      if (y > b.height - 26 * k) continue;
      final w = (3 + near * 1.4) * k, a = s.dress * lerp(1, .4, s.rain);
      _halo(b, x, y, 6 * k, a * n * .4);
      for (var j = 0; j < w; j++) {
        // La llama está abajo: arriba, el papel se apaga.
        final tone = lerp(.9, .56, (1 - j / w) * lerp(.8, 1, n));
        _box(b, x - w / 2, y - w + j, w, 1, tone, a);
      }
      _box(b, x - w / 2 - 1, y, w + 2, 1, .05, a);
      for (var j = 2; j < 6 * k; j += 2) {
        _box(b, x - 1 + math.sin(j + seconds * 2), y + j, 2, 1, 1, a * n * .6);
      }
    }
  }
  if (s.has(Decor.whale) && b.land.coast && !_tiny(b)) {
    // Una ballena se sumerge: asoma la cola, despacio, y deja espuma. Solo en el mar.
    final x = b.width * .345, y = hy + 21 * k;
    final up = smoothstep(-.75, -.1, math.sin(seconds * .32 + .6));
    final rows = (_tail.length * up).round();
    if (rows > 0) {
      _sprite(
        b,
        x - 8.5 * k,
        y - rows * k,
        _tail.sublist(0, rows),
        shine,
        s.dress,
      );
    }
    for (var i = 0; i < 7; i++) {
      final far = (i - 3) * 2.6 * k + math.sin(seconds * 1.4 + i) * k;
      _box(
        b,
        x + far - k,
        y + (i % 3) * k,
        2.4 * k,
        k * .8,
        lerp(.95, .6, n),
        s.dress * (.35 + up * .6),
      );
    }
  }
  if (s.has(Decor.dragonBoat) && !_tiny(b)) _paintDragon(b, s, seconds);
  if (s.has(Decor.splash) && !_tiny(b)) {
    // Agua que salta junto al embarcadero.
    for (var i = 0; i < 16; i++) {
      final t = (seconds * .8 + i * .381) % 1, side = (i * .618 % 1 - .5) * 2;
      final x = b.span * .44 + side * t * 17 * k;
      final y = hy + 2 * k - math.sin(t * math.pi) * (10 + i % 4 * 3) * k;
      _box(b, x, y, k, k, lerp(1, .8, n), s.dress * (1 - t * .4));
    }
  }
}

/// Lo que va en la hierba y la roca, delante de todo, y lo que cae.
void paintFeastFront(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  if (s.dress < .02) return;
  final k = b.unit, n = s.night, w = b.width, a = s.dress;
  if (s.has(Decor.confetti) || s.has(Decor.petals) || s.has(Decor.leaves)) {
    paintFalling(b, s, seconds);
  }
  if (_tiny(b)) return;
  final shine = _shine(b, s);
  if (s.has(Decor.eggs)) {
    for (final (i, at) in const [.36, .43, .49, .55].indexed) {
      final x = at * w, y = grassTop(b, noise, x) - (i.isEven ? 7 : 5) * k;
      _blob(b, x, y, 3.8 * k, 4.7 * k, 0, a);
      final dim = lerp(1, .75, n);
      _ball(b, x, y, 3 * k, 3.9 * k, shine, a, (lit, u, v) {
        // La banda y los lunares siguen la curva.
        final bow = v + u * u * .25;
        final painted = i.isEven
            ? (bow - .1).abs() < .2
            : math.sin(u * 4 + 1) * math.cos(v * 5) > .55;
        return (.3 + lit * .85 - (painted ? .36 : 0)) * dim;
      });
    }
  }
  if (s.has(Decor.kings)) {
    // Tres en fila por la hierba, camino del pueblo; más claros que ella, para verlos. Cada
    // uno con su corona y su farolillo.
    // Nunca por debajo de un píxel por celda: más pequeños perderían las patas.
    final c = math.max(1.0, k);
    for (final (i, at) in const [.17, .29, .41].indexed) {
      final x = at * w, step = math.sin(seconds * 2 + i * 2) > 0 ? 0 : 1;
      final y = grassTop(b, noise, x + 8 * c) - 5 * k - 13 * c - step;
      final lx = x + 15 * c, ly = y + 6 * c;
      _halo(b, lx, ly + c, 11 * k, a * n * .4);
      _sprite(b, x, y, _camel, shine, a, dim: lerp(.9, .62, n), cell: c);
      _tuft(b, x - c, y + 16 * c, 14 * c, a);
      _sprite(b, lx, ly, const ['AA', 'AA'], shine, a, glow: n, cell: c);
    }
  }
  if (s.has(Decor.sunflowers)) {
    for (final (i, (at, tall)) in const [
      (.215, 27.0),
      (.335, 20.0),
      (.38, 25.0),
    ].indexed) {
      final x0 = at * w, y0 = grassTop(b, noise, x0) + 2 * k;
      final lean = math.sin(seconds * .9 + i) * (.6 + windForce(s.wind) * 3);
      for (var j = 0.0; j < tall * k; j++) {
        final t = j / (tall * k);
        _box(b, x0 + lean * t * t * k, y0 - j, 1.2 * k, 1, 0, a);
      }
      for (var q = 0.0; q < 5 * k; q++) {
        final u = q / (5 * k), leaf = math.sin(u * math.pi) * 1.8 * k;
        final ly = y0 - tall * .45 * k - q * .5;
        _box(b, x0 + k + q, ly - leaf / 2, 1, leaf / 2, .3 * lerp(1, .5, n), a);
        _box(b, x0 + k + q, ly, 1, leaf / 2, .04, a);
      }
      _flower(b, x0 + lean * k, y0 - tall * k, 4.6 * k, s, a);
    }
  }
  if (s.has(Decor.blossom)) _paintBlossom(b, s, noise, a);
  if (s.has(Decor.bamboo)) _paintBamboo(b, s, noise, seconds, a);
  // En la roca, a la izquierda del gato: ahí va también el muñeco de nieve.
  final (cx, cy) = catSpot(b, noise);
  double rock(double x) {
    final t = ((x - cx - 9 * k) / (30 * k)).clamp(-1.0, 1.0);
    return cy + 9 * k - 13 * k * math.sqrt(1 - t * t);
  }

  final room = a * (1 - smoothstep(.2, .5, s.snow));
  if (room < .02) return;
  void flame(double x, double y, int i, double lit) {
    final blow = math.sin(seconds * 7 + i * 2.4) > .3 ? 1 : 0;
    _box(b, x - .6 * k, y - 2.4 * k, 1.6 * k, 2.4 * k, 1, room * lit);
    _box(b, x - .2 * k, y - 3.4 * k - blow, k, k + blow, 1, room * lit);
    _halo(b, x, y - 2 * k, 8 * k, room * lit * (.1 + n * .28));
  }

  final alight = lerp(1, .25, s.rain);
  void candle(double x, double y, double h, int i) {
    _box(b, x - 2.2 * k, y - h - 1, 5 * k, h + 1, 0, room);
    final wide = math.max(2, (3.4 * k).round());
    for (var j = 0; j < h; j++) {
      for (var q = 0; q < wide; q++) {
        // Cilindro: un lado en sombra, y la cera brilla junto a la llama.
        final u = q / (wide - 1) * 2 - 1, top = 1 - j / h;
        final wax =
            .56 + shine(x, y, u * .4, 0) + top * lerp(.12, .42 * alight, n);
        _mix(b, (x - k).round() + q, y - h + j, wax.clamp(0.0, 1.0), room);
      }
    }
    flame(x, y - h - .4 * k, i, alight);
  }

  // Lo que se pone en la roca, con el pie en ella.
  void put(List<String> rows, double at, {double glow = 0}) {
    final x = cx + at * k, y = rock(x) + 2 * k;
    final wide = rows.first.length * k, left = x - wide / 2;
    if (glow > 0) _halo(b, x, y - 5 * k, 10 * k, room * glow * .22);
    _sprite(
      b,
      left,
      y - rows.length * k,
      rows,
      shine,
      room,
      glow: glow,
      dim: lerp(1, .74, n),
    );
    _tuft(b, left - k, y + k, wide + 2 * k, room);
  }

  final cup = s.has(Decor.cup);
  if (s.has(Decor.candles)) {
    for (final (i, (at, tall)) in const [
      (-17.5, 5.0),
      (-11.5, 8.0),
      (-5.5, 5.6),
    ].indexed) {
      if (i == 2 && cup) continue;
      final x = cx + at * k;
      candle(x, rock(x) + k, tall * k, i);
    }
  }
  if (cup) put(_cup, -4.5);
  if (s.has(Decor.book)) put(_book, -13);
  if (s.has(Decor.masu)) put(_masu, -9);
  if (s.has(Decor.rabbit)) put(_rabbit, -9, glow: n * .4);
  if (s.has(Decor.wreath)) {
    // La corona de luces de Santa Lucía, posada en la roca.
    final x = cx - 11 * k, y = rock(x) + k;
    for (final (i, dx) in const [-6.0, -2.0, 2.0, 6.0].indexed) {
      candle(x + dx * k, y - 3 * k, 5 * k, i);
    }
    _sprite(
      b,
      x - 8.5 * k,
      y - 4 * k,
      _wreath,
      shine,
      room,
      dim: lerp(1, .8, n),
    );
  }
  if (s.has(Decor.menorah)) {
    // Una luz más cada noche, además de la de en medio. La víspera ya es la primera.
    final x = cx - 13 * k, y = rock(x) + k;
    // Primero el contorno y encima el metal, claro: si no, se pierde en el mar.
    for (final (grow, metal) in [(1.0, 0.0), (0.0, lerp(.8, .5, n))]) {
      void bit(double px, double py, double wide, double high, double lit) =>
          _box(
            b,
            px - grow,
            py - grow,
            wide + grow * 2,
            high + grow * 2,
            metal * lit,
            room,
          );
      bit(x - .6 * k, y - 13 * k, 1.4 * k, 13 * k, .9);
      bit(x - 4 * k, y - k, 8 * k, 1.4 * k, 1);
      for (var arm = 1; arm <= 4; arm++) {
        final r = arm * 3 * k;
        for (var t = 0.0; t <= math.pi; t += .05) {
          // El metal brilla abajo de cada curva.
          bit(
            x - math.cos(t) * r,
            y - 13 * k + math.sin(t) * r * .8,
            math.max(1, k * .8),
            math.max(1, k * .8),
            .75 + math.pow(math.sin(t), 6) * .25,
          );
        }
      }
    }
    flame(x, y - 14 * k, 9, alight);
    for (var i = 0; i < math.min(8, s.feastDay); i++) {
      final slot = i < 4 ? 4 - i : 3 - i;
      _box(b, x + slot * 3 * k, y - 16.4 * k, k, 2.6 * k, 1, room * alight);
      _halo(b, x + slot * 3 * k, y - 15.5 * k, 5 * k, room * n * .2);
    }
  }
  if (s.has(Decor.pumpkin) || s.has(Decor.gourd)) {
    final x = cx - 10 * k, y = rock(x) - 4 * k;
    _blob(b, x, y, 6.2 * k, 5 * k, 0, room);
    _ball(b, x, y, 5.3 * k, 4.1 * k, shine, room, (lit, u, v) {
      // Los gajos se juntan arriba y abajo.
      final turn = u / math.sqrt(math.max(.08, 1 - v * v * .8));
      final rib = math.cos(turn * 8.5) * .15;
      return (.4 + lit * .56 + rib) * lerp(1, .72, n);
    });
    _box(b, x - .6 * k, y - 6.4 * k, 1.6 * k, 2.2 * k, 0, room);
    if (s.has(Decor.pumpkin)) {
      final lit = lerp(.02, 1, smoothstep(.2, .6, n));
      final wink = .85 + math.sin(seconds * 5) * .15;
      for (final dx in const [-2.8, 1.0]) {
        _box(b, x + dx * k, y - 1.6 * k, 1.8 * k, 1.6 * k, lit * wink, room);
      }
      _box(b, x - 3 * k, y + 1.2 * k, 6 * k, k, lit * wink, room);
      _box(b, x - 1.6 * k, y + 2 * k, 3.2 * k, k, lit * wink, room);
      _halo(b, x, y, 11 * k, room * n * .22);
    }
  }
}

/// Confeti, pétalos u hojas: pocos, despacio y hacia donde sopla el viento.
void paintFalling(ToneBuffer b, SceneState s, double seconds) {
  final k = b.unit, a = s.dress * _dry(s) * _calm(s);
  if (a < .02) return;
  final confetti = s.has(Decor.confetti), leaves = s.has(Decor.leaves);
  final many = confetti
      ? 26
      : leaves
      ? 13
      : (s.feast?.isSeason ?? false)
      ? 9
      : 14;
  // Semilla propia: no toca el orden de lo demás.
  final r = SceneRandom(8803);
  final force = windForce(s.wind), size = math.max(1.0, 1.5 * k);
  for (var i = 0; i < many; i++) {
    final at = r.next(), late = r.next(), pace = r.next();
    final t = (late + seconds * (.035 + pace * .03)) % 1;
    final x =
        at * b.width +
        math.sin(seconds * (.7 + pace) + late * 30) * 7 * k +
        t * (12 + 90 * force) * s.blow * k;
    final y = b.height * (.14 + t * .72);
    // Se ponen de canto al girar.
    final flat = math.sin(seconds * (2 + pace * 2) + late * 20) > 0;
    final tone = switch (i % 3) {
      _ when leaves => i.isEven ? .03 : .95,
      0 when confetti => .06,
      1 when confetti => .5,
      _ => 1.0,
    };
    final fade = a * smoothstep(0, .1, t) * (1 - smoothstep(.9, 1, t));
    final px = x % b.width;
    _box(
      b,
      px,
      y,
      flat ? size * (leaves ? 2.2 : 1.6) : size,
      flat ? size : size * (leaves ? 1.6 : 1.3),
      tone,
      fade,
    );
  }
}

const _heart = [
  '.oo.oo.',
  'o##o##o',
  'o#####o',
  'o#####o',
  '.o###o.',
  '..o#o..',
  '...o...',
];

/// Camello con su jinete coronado, hacia la derecha.
const _camel = [
  '.....A.A........',
  '.....AAA........',
  '.....CCC........',
  '....AAAA.....AA.',
  '....AAAAA...AAAA',
  '...AAAAAA...BB..',
  '...DDDDDD...BB..',
  '..BBBBBBBB.BBB..',
  '.BBBBBBBBBBBB...',
  'BBBBBBBBBBBB....',
  'BBBBBBBBBBB.....',
  'C.CC....CC......',
  '..CC....CC......',
  '..CC....CC......',
  '..CC....CC......',
];

/// Farol de metal y cristal, de Ramadán.
const _fanous = ['..D..', '.DDD.', 'DDDDD', 'DAAAD', 'DABAD', 'DAAAD', '.DDD.'];

/// Farolillo de papel con forma de loto.
const _lotus = [
  '...A...',
  '.A.A.A.',
  'AABABAA',
  'ABABABA',
  '.ABABA.',
  '..CCC..',
];

/// Farol de seda coreano, de dos tonos.
const _silk = [
  '.EEE.',
  'DDDDD',
  'DDDDD',
  'DDDDD',
  'AAAAA',
  'AAAAA',
  'AAAAA',
  '.EEE.',
];

/// Caja de madera con las judías que se tiran en Setsubun.
const _masu = [
  '...A.AA...',
  '.AABAABAA.',
  'BBBBBBBBBB',
  'AAAAAACCCC',
  'AAAAAACCCC',
  'AAAAAACCCC',
  'AAAAAACCCC',
];

/// Conejo de papel, el de la Luna.
const _rabbit = [
  '.AA.AB....',
  '.AA.AB....',
  '.AA.AB....',
  '..AAAA....',
  '.AAAAAB...',
  '.AEAAAB...',
  '.AAAAAABB.',
  '..AAAAAABB',
  '..AAAAAABB',
  '..AAAAABBB',
  '..AA.AABB.',
];
const _cup = ['AAABC', 'AAABC', 'AAABC', '.ABC.', '..B..', '..B..', '.ABC.'];

/// Libro abierto y rosa, del Día del Libro.
const _book = [
  '.............BAB.',
  '.............ACAB',
  '.AAAA.AAAA...BAB.',
  'AAAAACAAAAB...E..',
  'ABBBACABBAB..EE..',
  'AAAAACAAAAB...EE.',
  'ABBBACABBAB...E..',
  'AAAAACAAAAB...E..',
  'DDDDDEDDDDD...E..',
];

/// Cola de ballena que se hunde.
const _tail = [
  '.DD...........DD.',
  'DEEED.......DEEED',
  '.EEEEED...DEEEEE.',
  '...EEEEE.EEEEE...',
  '.....EEEEEEE.....',
  '......EEEEE......',
  '......EEEE.......',
  '......EEE........',
  '......EEE........',
];
const _wreath = [
  '..DCDCDCDCDCDCD..',
  'DCDDCDDCDDCDDCDDC',
  'CDDCDDCDDCDDCDDCD',
  '..DCDCDCDCDCDCD..',
];

const _inks = {'A': .92, 'B': .7, 'C': .47, 'D': .24, 'E': .04};

/// Una pieza en celdas enteras: de la A, clara, a la E, casi negra. Le da la luz del sol o de
/// la luna y, con [glow], la A brilla desde dentro y se apaga hacia fuera. Sin contorno negro,
/// que la recortaba del fondo: solo un borde a media tinta por los lados y por debajo.
void _sprite(
  ToneBuffer b,
  double x,
  double y,
  List<String> rows,
  _Shine shine,
  double a, {
  double glow = 0,
  double dim = 1,
  double? cell,
}) {
  final k = cell ?? b.unit, x0 = x.round(), y0 = y.round();
  final w = math.max(1, (rows.first.length * k).round());
  final h = math.max(1, (rows.length * k).round());
  String at(int i, int j) => i < 0 || j < 0 || i >= w || j >= h
      ? '.'
      : rows[j * rows.length ~/ h][i * rows.first.length ~/ w];
  for (var j = -1; j <= h; j++) {
    for (var i = -1; i <= w; i++) {
      final ink = _inks[at(i, j)];
      if (ink == null) {
        final near =
            at(i - 1, j) != '.' || at(i + 1, j) != '.' || at(i, j - 1) != '.';
        if (near) _mix(b, x0 + i, y0 + j, .08, a * .66);
        continue;
      }
      final u = w < 4 ? 0.0 : i / (w - 1) * 2 - 1;
      final v = h < 4 ? 0.0 : j / (h - 1) * 2 - 1;
      // Lo oscuro es silueta: no coge luz.
      final lit = ink < .1 ? 0.0 : shine(x + i, y + j, u * .35, -v * .3) * .6;
      final tone = (ink + lit) * dim;
      final inner = 1.04 - (u * u + v * v) * .13;
      _mix(
        b,
        x0 + i,
        y0 + j,
        lerp(tone, ink > .6 ? inner : tone, glow).clamp(0.0, 1.0),
        a,
      );
    }
  }
}

/// Unas briznas por delante del pie de algo, para que esté metido en la hierba y no encima.
void _tuft(ToneBuffer b, double x, double y, double w, double a) {
  final k = b.unit;
  for (var i = 0.0, n = 0; i <= w; i += 3 * k, n++) {
    final tall = (1.6 + (n * 7 % 5) * .55) * k;
    for (var j = 0.0; j < tall; j++) {
      _mix(b, x + i + (n.isEven ? j : -j) * .22, y - j, 0, a);
    }
  }
}

/// Bombilla: de noche parpadea despacio, cada una a su tiempo.
void _bulb(ToneBuffer b, SceneState s, num x, num y, int i, double seconds) {
  final on = math.sin(seconds * 1.3 + i * 2.1) > -.5 ? 1.0 : .55;
  final day = i.isEven ? .1 : .98;
  final size = math.max(1.0, 1.1 * b.unit);
  _box(b, x, y, size, size, lerp(day, on, s.night), s.dress);
  if (s.night > .2) _halo(b, x, y, 2.6 * b.unit, s.dress * s.night * on * .2);
}

/// Una cuerda desde un poste del embarcadero hasta la primera casa, con [count]
/// adornos colgados que se mecen.
void _line(
  ToneBuffer b,
  SceneState s,
  Noise noise,
  double a,
  double seconds,
  int count,
  void Function(double x, double y, int i, double swing) hang,
) {
  final k = b.unit;
  final x0 = b.span * .405, y0 = b.horizon - 17 * k;
  final x1 = b.span * .515;
  final y1 = ground(b, noise, b.span * .512 + 6.5 * k) - 11 * k;
  // De noche, más clara que el mar y el cielo: a su mismo tono, los farolillos quedaban
  // sueltos.
  final rope = lerp(.06, .72, s.night);
  _box(b, x0, y0, 1.2 * k, 21 * k, rope, a);
  (double, double) at(double t) =>
      (lerp(x0, x1, t), lerp(y0, y1, t) + math.sin(t * math.pi) * 5 * k);
  for (var t = 0.0; t <= 1; t += .01) {
    final (x, y) = at(t);
    _mix(b, x, y, rope, a);
  }
  final force = windForce(s.wind);
  for (var i = 0; i < count; i++) {
    final (x, y) = at((i + .5) / count);
    hang(
      x,
      y,
      i,
      (math.sin(seconds * 1.6 + i) * .4 + .6) * s.blow * force * 2 * k,
    );
  }
}

/// Carpas de tela en su mástil, con la boca al viento.
void _paintCarp(ToneBuffer b, SceneState s, double seconds, double a) {
  final k = b.unit, x0 = b.span * .455, y0 = b.horizon - 46 * k;
  final force = windForce(s.wind), shine = _shine(b, s);
  _box(b, x0, y0 - 3 * k, 1.2 * k, 53 * k, lerp(.06, .72, s.night), a);
  // Dos, gordas y lisas: con escamas y tres seguidas parecían rayas.
  for (final (i, (long, body)) in const [(23.0, .74), (18.0, .34)].indexed) {
    final length = long * k, y = y0 + (3 + i * 17) * k;
    for (var j = 0.0; j < length; j++) {
      final t = j / length;
      final fall = (1 - force) * t * t * 6 * k;
      final wave = math.sin(seconds * 4 - t * 5 + i) * t * 1.4 * k;
      // El cuerpo se estrecha y la cola se abre en dos.
      final tail = t > .78;
      final half = (tail ? 2 + (t - .78) * 18 : 5.2 - t * 4) * k;
      final fork = t > .88 ? (t - .88) * 22 * k : -1.0;
      final x = x0 + (s.blow < 0 ? -1 : 1.2 * k) + j * s.streamer;
      for (var v = -half; v <= half; v++) {
        if (v.abs() < fork) continue;
        final edge =
            v.abs() > half - 1 || j < 1 || (tail && v.abs() < fork + 1);
        // Es un tubo: claro por arriba y en sombra por la panza.
        final round = shine(x, y + v, 0, -v / half * .4);
        final band = t > .3 && t < .38 ? -.3 : 0.0;
        final tone = edge
            ? math.max(.08, body - .42)
            : (body + round + band).clamp(0.06, 1.0);
        _mix(b, x, y + fall + wave + v, lerp(tone, tone * .85, s.night), a);
      }
    }
    // El ojo, grande.
    final ex = x0 + (s.blow < 0 ? -1 : 1) * 4 * k;
    _box(b, ex - k, y - 2 * k, 2 * k, 2 * k, body > .5 ? 0 : 1, a);
  }
}

/// Hoguera en la orilla, al pie del pueblo.
void _paintBonfire(
  ToneBuffer b,
  SceneState s,
  Noise noise,
  double seconds,
  double a,
) {
  final k = b.unit, x = b.span * .535, y = b.horizon + 3 * k;
  _halo(b, x, y - 4 * k, 20 * k, a * (.08 + s.night * .4));
  _box(b, x - 5 * k, y, 10 * k, 1.8 * k, .03, a);
  for (var i = -4 * k; i <= 4 * k; i++) {
    final t = 1 - (i / (4.5 * k)).abs();
    final lick = noise.soft(i * 6 / k + 40, seconds * 34);
    final tall = t * (6 + lick * 11) * k;
    for (var j = 0.0; j < tall; j++) {
      // Blanca en el corazón; se apaga hacia la punta y los lados.
      final core = 1.12 - math.pow(j / tall, 2) * .6 - (1 - t) * .34;
      _mix(b, x + i, y - j, core.clamp(0.0, 1.0), a);
    }
  }
  // Chispas y su reflejo en el agua.
  for (var i = 0; i < 6; i++) {
    final t = (seconds * .55 + i * .37) % 1;
    _mix(
      b,
      x + math.sin(i * 5 + t * 5) * 5 * k,
      y - (9 + t * 20) * k,
      1,
      a * (1 - t) * (.3 + s.night * .7),
    );
  }
  for (var j = 3.0; j < 14 * k; j += 2) {
    final wave = math.sin(j * 1.3 + seconds * 3) * 2 * k;
    _box(b, x + wave - 2 * k, y + j, 4 * k, 1, 1, a * s.night * .6);
  }
}

/// Barco dragón: casco largo y bajo, la cabeza alta y los remos a la vez.
void _paintDragon(ToneBuffer b, SceneState s, double seconds) {
  final k = b.unit, a = s.dress * _calm(s);
  if (a < .02) return;
  final x0 = b.width * (.42 + math.sin(seconds * .06) * .03);
  final y = b.horizon + 27 * k + (math.sin(seconds * 1.4) > 0 ? 1 : 0);
  final stroke = math.sin(seconds * 3.4), light = lerp(1, .75, s.night);
  final shine = _shine(b, s);
  void row(double x, double up, List<String> rows, {double tone = .03}) {
    for (var j = 0; j < rows.length * k; j++) {
      final line = rows[math.min(rows.length - 1, j ~/ k)];
      for (var i = 0; i < line.length * k; i++) {
        final c = line[math.min(line.length - 1, i ~/ k)];
        if (c == '.') continue;
        // La borda recibe la luz; la panza queda en sombra.
        final down = j / (rows.length * k);
        final wood = tone + shine(x0 + x * k + i, y, 0, .34 * (1 - 2 * down));
        _mix(
          b,
          x0 + x * k + i,
          y - up * k + j,
          c == '#' ? math.max(.03, wood) : light * (1 - down * .3),
          a,
        );
      }
    }
  }

  for (var q = 0; q < 5; q++) {
    row(q * 5 - 12, 7, const ['.##', '.##', '###', '###', '###']);
    for (var j = 0.0; j < 8 * k; j++) {
      _mix(
        b,
        x0 + (q * 5 - 9 + stroke * j / k * .5) * k,
        y + j - 2 * k,
        .03,
        a,
      );
    }
  }
  row(-20, 3, const [
    '##.....................................',
    '#######################################',
    '.##ooo#ooo#ooo#ooo#ooo#ooo#ooo#ooo####.',
    '..###################################..',
  ]);
  row(17, 11, const [
    '##.#...',
    '.#####.',
    '.##o###',
    '.######',
    '.###...',
    '.###...',
    '###....',
    '###....',
  ]);
  row(-21, 8, const ['#.#', '###', '.##', '.##', '.##']);
  // Un farolillo en la proa y otro en la popa: de noche no se veía.
  for (final (x, up) in const [(-22.0, 12.0), (15.0, 15.0)]) {
    final lx = x0 + x * k, ly = y - up * k;
    _box(b, lx + 1.5 * k, ly, k, up * k - 3 * k, .03, a);
    _halo(b, lx + 2 * k, ly + 2 * k, 9 * k, a * s.night * .35);
    _sprite(b, lx, ly, const ['AAA', 'AAA', 'AAA'], shine, a, glow: s.night);
    for (var j = 6.0; j < 16 * k; j += 2) {
      final wave = math.sin(j + seconds * 2);
      _box(b, lx + k + wave, y + j, 2 * k, 1, 1, a * s.night * .55);
    }
  }
}

void _blob(
  ToneBuffer b,
  double cx,
  double cy,
  double rx,
  double ry,
  double tone,
  double a,
) {
  for (var y = (cy - ry).floor(); y <= cy + ry; y++) {
    for (var x = (cx - rx).floor(); x <= cx + rx; x++) {
      final u = (x + .5 - cx) / rx, v = (y + .5 - cy) / ry;
      if (u * u + v * v <= 1) _mix(b, x, y, tone, a);
    }
  }
}

/// Girasol: pétalos claros con borde y el centro oscuro.
void _flower(
  ToneBuffer b,
  double cx,
  double cy,
  double r,
  SceneState s,
  double a,
) {
  final light = lerp(1, .62, s.night), shine = _shine(b, s);
  for (var y = -r - 1; y <= r + 1; y++) {
    for (var x = -r - 1; x <= r + 1; x++) {
      final d = math.sqrt(x * x + y * y);
      final petal = r * (.82 + .18 * math.cos(math.atan2(y, x) * 9));
      if (d > petal + 1) continue;
      _mix(
        b,
        cx + x,
        cy + y,
        // Pétalos con más luz por fuera; el centro, un botón abombado.
        d > petal
            ? 0
            : d < r * .42
            ? .04 +
                  _onBall(cx, cy, x / (r * .42), y / (r * .42), shine) *
                      .3 *
                      light
            : (.52 +
                          d / r * .38 +
                          shine(cx + x, cy + y, x / r * .35, -y / r * .35))
                      .clamp(0.0, 1.0) *
                  light,
        a,
      );
    }
  }
}

/// Rama de almendro que entra por la izquierda, con sus flores.
void _paintBlossom(ToneBuffer b, SceneState s, Noise noise, double a) {
  final k = b.unit, x0 = b.width * .185, y0 = grassTop(b, noise, x0) + 2 * k;
  final light = lerp(1, .7, s.night), shine = _shine(b, s);
  void branch(double x, double y, double angle, double length, int depth) {
    var px = x, py = y, turn = angle;
    for (var j = 0.0; j < length; j++) {
      turn += (noise.soft(px * 4 / k, py * 4 / k) - .5) * .09;
      px += math.cos(turn);
      py -= math.sin(turn);
      _box(
        b,
        px,
        py,
        math.max(1, (2.4 - depth * .8) * k * (1 - j / length * .5)),
        1,
        0,
        a,
      );
      if (depth > 0 && (j / k).floor() % 4 == 1 && j % k < 1) {
        final side = (j / k).floor() % 8 < 4 ? 1.6 : -1.6;
        final fx = px + side * k, fy = py - k;
        _ball(b, fx + k / 2, fy + k / 2, 2.2 * k, 2.2 * k, shine, a, (
          lit,
          u,
          v,
        ) {
          return u * u + v * v < .1 ? .3 : (.42 + lit * .7) * light;
        });
      }
    }
    if (depth < 2) {
      branch(px, py, turn + .5, length * .62, depth + 1);
      branch(px, py, turn - .55, length * .7, depth + 1);
    }
  }

  branch(x0, y0, 1.25, 19 * k, 0);
}

/// Caña de bambú gruesa, con sus nudos, y las tiras de los deseos.
void _paintBamboo(
  ToneBuffer b,
  SceneState s,
  Noise noise,
  double seconds,
  double a,
) {
  final k = b.unit, x0 = b.width * .32, y0 = grassTop(b, noise, x0) + 2 * k;
  final force = windForce(s.wind), n = s.night;
  final shine = _shine(b, s);
  final sway = math.sin(seconds * .8) * (.6 + force * 3) * k;
  final tall = 54 * k;
  double lean(double t) => t * t * (12 * k + sway);
  final foot = y0.round();
  for (var j = 0; j < tall; j++) {
    final t = j / tall, x = (x0 + lean(t)).round(), y = foot - j;
    final wide = math.max(1, ((3.8 - t * 1.8) * k).round());
    final knot = (j / k).floor() % 10 == 9;
    // Sombra solo por la derecha: con los dos bordes negros parecía pegado.
    _box(b, x + wide, y, 1, 1, .06, a);
    if (knot) {
      _box(b, x, y, wide, 1, .06, a);
      continue;
    }
    for (var q = 0; q < wide; q++) {
      final u = wide < 2 ? 0.0 : q / (wide - 1) * 2 - 1;
      final cane = .6 + shine(x + q + .5, y + .5, u * .5, 0);
      _mix(b, x + q, y, (cane * lerp(1, .8, n)).clamp(.1, 1.0), a);
    }
  }
  for (final (i, (at, side)) in const [
    (.42, -1),
    (.58, 1),
    (.74, -1),
    (.92, 1),
  ].indexed) {
    final x = x0 + lean(at) + (side > 0 ? 2 * k : 0), y = y0 - tall * at;
    // La rama, dos hojas y, de la punta, su deseo.
    for (var q = 0.0; q < 8 * k; q++) {
      final u = q / (8 * k);
      _box(b, x + side * q, y - math.sin(u * 3.1) * 2 * k, 1, k, 0, a);
      final leaf = math.sin(u * 3.1) * 2 * k;
      _box(b, x + side * q, y - 3 * k - u * 3 * k, 1, leaf, 0, a);
    }
    final swing = math.sin(seconds * 1.7 + i * 2) * (.4 + force * 1.6) * k;
    final paper = i.isEven ? 'A' : 'B';
    _sprite(
      b,
      x + side * 7 * k - 1.5 * k + swing,
      y + k,
      List.filled(8, paper * 3),
      shine,
      a,
      dim: lerp(1, .85, n),
    );
  }
}

import 'dart:math' as math;

import '../cat_play.dart';
import '../noise.dart';
import '../scene_params.dart';
import '../relief_map.dart';
import '../tone_buffer.dart';
import 'land_painter.dart';
import '../../domain/feast.dart';
import '../../domain/landscape.dart';
import 'orb_painter.dart';

/// El gato, sentado y mirando al mar.
const _cat = [
  '..#.......#.........',
  '..##.....##.........',
  '..###...###.........',
  '..#########.........',
  '.###########........',
  '.###########........',
  '.###########........',
  '.###########........',
  '..#########.........',
  '...#######..........',
  '...########.........',
  '...#########........',
  '..###########.......',
  '..############......',
  '..#############.....',
  '..##############....',
  '..##############....',
  '..###############...',
  '..###############...',
  '..###############...',
  '..###############...',
  '..###.##########....',
];

final _catHead = _cat.sublist(0, 9);

/// Con la oreja derecha agachada.
final _catTwitch = [
  '..#.................',
  '..##................',
  '..###....##.........',
  ..._cat.sublist(3, 9),
];

/// Con las orejas gachas, cortas y hacia fuera, por la lluvia.
final _catWet = [
  '....................',
  '....................',
  '.##.......##........',
  '.####...####........',
  '.###########........',
  ..._cat.sublist(5, 9),
];

/// Hecho un ovillo.
const _catAsleep = [
  '...........####.....',
  '.........########...',
  '.#....#.##########..',
  '.##..##.###########.',
  '.##################.',
  '####################',
  '####################',
  '####################',
  '.###################',
  '..#################.',
];

/// Solo el lomo, para respirar.
final _catBack = [
  for (final row in _catAsleep.take(5)) '........${row.substring(8)}',
];

/// Ojo cerrado de gusto, corazón, zeta y mariposa. Siempre a su tamaño.
const _happy = ['.#.', '#.#'];
const _heart = ['.#.#.', '#####', '#####', '.###.', '..#..'];
const _zed = ['#####', '...#.', '..#..', '.#...', '#####'];

/// Alas de arriba grandes y de abajo pequeñas, con sus manchas; abiertas y a medio cerrar.
const _wings = [
  [
    '.###...###.',
    '#####.#####',
    '#oo##.##oo#',
    '#####.#####',
    '.####.####.',
    '..###.###..',
    '.#o##.##o#.',
    '.###...###.',
  ],
  [
    '...#...#...',
    '..##...##..',
    '..###.###..',
    '..#o#.#o#..',
    '..###.###..',
    '...##.##...',
    '...#o.o#...',
    '...##.##...',
  ],
];

/// Capa final: hierbas, pitas y el gato, del color del panel de debajo.
///
/// Los juncos se mueven si hace viento; el gato, siempre un poco.
void paintForeground(
  ToneBuffer b,
  SceneState s,
  Noise noise,
  double seconds, [
  CatPlay? play,
]) {
  final w = b.width, k = b.unit;
  final breeze = -.6 * k;
  double top(num x) => grassTop(b, noise, x);
  _paintBank(b, s, noise, top);
  if (b.land.kind != LandKind.cove) {
    _paintNear(b, s, noise, seconds, top);
    _paintSeat(b, s, noise, seconds, play);
    return;
  }
  // Briznas: finas, torcidas y algo vencidas.
  final r = SceneRandom(2024);
  final blades = (w / k * 1.7).round();
  for (var i = 0; i < blades; i++) {
    final x = r.next() * w, tall = r.next();
    final length = (3 + tall * tall * tall * 17) * k;
    final lean = r.range(-.35, .35) * length;
    final y = top(x) + 2;
    for (var j = 0.0; j < length; j++) {
      final t = j / length;
      b.put(x + lean * t * t + breeze * t * t * tall * 2, y - j, 0);
    }
  }
  // Juncos altos a los lados.
  final force = windForce(s.wind);
  // Más deprisa cuanto más viento. Con lo recorrido, y no con la velocidad, para que
  // no den un salto cuando cambia.
  final beat = seconds * 1.1 + s.run(seconds) * .07;
  for (final (at, tall) in const [
    (.03, 40.0),
    (.075, 53.0),
    (.11, 36.0),
    (.155, 45.0),
    (.93, 34.0),
    (.965, 45.0),
  ]) {
    final x = at * w, y = top(x) + 2, length = tall * k;
    final rest = breeze * 1.6 + (at < .5 ? 2 : -2) * k;
    for (var j = 0.0; j < length; j++) {
      final t = j / length;
      // La racha llega antes a unos que a otros, y la punta va con retraso.
      final phase = beat + at * 9 - t * .7;
      final sway = math.sin(phase) * .7 + math.sin(phase * 2.3 + tall) * .3;
      // Hacia donde cae la lluvia.
      final push = (sway * 5.5 + 8 * s.blow) * force * k * tall / 45;
      final px = x + (rest + push) * t * t;
      b.put(px, y - j, 0);
      if (t > .72) {
        final half = math.sin((t - .72) / .28 * math.pi) * 1.9 * k;
        b.rect(px - half, y - j, half * 2 + 1, 1, 0);
      }
    }
  }
  _agave(b, w * .27, top(w * .27) + 4 * k, 24 * k);
  _agave(b, w * .86, top(w * .86) + 4 * k, 19 * k);
  _paintSeat(b, s, noise, seconds, play);
}

/// La roca del gato, o la chimenea en la ciudad, y él encima.
void _paintSeat(
  ToneBuffer b,
  SceneState s,
  Noise noise,
  double seconds,
  CatPlay? play,
) {
  final k = b.unit;
  final (cx, cy) = catSpot(b, noise);
  if (b.land.kind == LandKind.city) {
    // Una chimenea ancha, con su remate.
    b
      ..rect(cx - 7 * k, cy, 36 * k, 2.4 * k, 0)
      ..rect(cx - 5 * k, cy, 32 * k, b.height - cy, 0);
  }
  b
    ..disc(
      cx + 9 * k,
      cy + 9 * k,
      (b.land.kind == LandKind.city ? 15 : 30) * k,
      13 * k,
      0,
    )
    // Que no asome el mar entre el gato y la roca.
    ..rect(cx + 2 * k, cy - 5 * k, 20 * k, 4 * k, 0);
  final c = k * 1.3, y = cy - 25 * c;
  paintCat(b, s, seconds, cx, y, c, play);
  _rimLight(b, s, cx, y, c);
  if (play != null && play.visible) paintLure(b, s, seconds, play);
}

/// Dónde empieza la hierba de delante.
double grassTop(ToneBuffer b, Noise noise, num x) =>
    // En la ciudad, una azotea: llana.
    b.land.kind == LandKind.city
    ? b.height - 17 * b.unit
    : b.height -
          (9 + noise.soft(x * .9 / b.unit, 100) * 12) * b.unit -
          // El suelo sube hacia los lados y deja ver el mar en el centro.
          math.pow((x / b.width - .5).abs() * 2, 3) * 13 * b.unit;

/// La esquina del gato sobre su roca, que tiene el centro 9 más allá y 9 más abajo.
(double, double) catSpot(ToneBuffer b, Noise noise) {
  final x = b.width * (b.round ? .7 : .64), k = b.unit;
  return (x, grassTop(b, noise, x + 8 * k) - (b.round ? 15 : 5) * k);
}

/// Lo que hay a los lados de Cala en los demás paisajes.
void _paintNear(
  ToneBuffer b,
  SceneState s,
  Noise noise,
  double seconds,
  double Function(num) top,
) {
  final w = b.width, k = b.unit, force = windForce(s.wind);
  final beat = seconds * 1.1 + s.run(seconds) * .07;
  double push(double at, double tall) =>
      ((math.sin(beat + at * 9) * .7 + math.sin(beat * 2.3 + tall) * .3) * 5.5 +
          8 * s.blow) *
      force *
      k *
      tall /
      45;
  final r = SceneRandom(2024);
  switch (b.land.kind) {
    case LandKind.city:
      final y = top(0);
      // El pretil, con un filo de luz.
      b.rect(0, y - 1, w, 1, lerp(.42, k < .75 ? .06 : .2, s.night));
      // Macetas a los dos lados, con su borde a la luz.
      for (final (at, size) in const [(.1, 19.0), (.92, 16.0)]) {
        final x = at * w, rim = y - 11 * k;
        _agave(b, x, rim + k, size * k);
        for (var j = 0.0; j < 11 * k; j++) {
          final half = (6 - j / k * .22) * k;
          b.rect(x - half, rim + j, half * 2, 1, 0);
        }
        b
          ..rect(x - 7.4 * k, rim, 14.8 * k, 3 * k, 0)
          ..rect(x - 7.4 * k, rim, 14.8 * k, 1, lerp(.42, .2, s.night));
      }
    case LandKind.mountain || LandKind.forest:
      _blades(b, r, top, 9, push);
      for (final (at, tall) in const [
        (.0, 62.0),
        (.085, 44.0),
        (.16, 27.0),
        (.9, 34.0),
        (.985, 58.0),
      ]) {
        _fir(b, at * w, top(at * w) + 5 * k, tall * k, push(at, tall) * .4);
      }
    case LandKind.savanna || LandKind.steppe:
      _blades(b, r, top, 24, push);
    case LandKind.atlantic:
      // Hierba alta y vencida.
      _blades(b, r, top, 18, push);
    case LandKind.plateau:
      _blades(b, r, top, 7, push);
      for (final (at, size) in const [(.045, 52.0), (.15, 27.0), (.95, 38.0)]) {
        _cactus(b, at * w, top(at * w) + 4 * k, size * k);
      }
    case LandKind.canals:
      _blades(b, r, top, 7, push);
      // Tulipanes sueltos: la copa con sus tres picos y una hoja larga al pie.
      for (final (at, tall) in const [
        (.02, 30.0),
        (.065, 21.0),
        (.11, 27.0),
        (.16, 17.0),
        (.215, 21.0),
        (.88, 17.0),
        (.925, 25.0),
        (.975, 20.0),
      ]) {
        final foot = at * w, base = top(foot) + 2;
        final x = foot + push(at, tall), y = base - tall * k;
        b
          ..line(foot, base, x, y, 0, thick: k > .9 ? 1.4 : 1)
          ..bitmap(_tulip, x - 4.7 * k, y - 7 * k, 0, k: k * 1.35);
        final side = foot < w / 2 ? 1 : -1;
        for (var j = 0.0; j < tall * .55 * k; j++) {
          final t = j / (tall * .55 * k);
          b.rect(
            foot + side * t * t * 6 * k,
            base - j,
            math.max(1, math.sin(t * math.pi) * 2.2 * k),
            1,
            0,
          );
        }
      }
    case LandKind.vineyard:
      _blades(b, r, top, 8, push);
      // Una cepa a cada lado, con hojas y racimos.
      for (final (at, tall) in const [(.11, 38.0), (.93, 32.0)]) {
        _vine(b, s, at * w, top(at * w) + 4 * k, tall, push(at, tall) * .3);
      }
    case LandKind.rice:
      _blades(b, r, top, 9, push);
      // Cañas de bambú.
      for (final (at, tall) in const [
        (.02, 78.0),
        (.075, 58.0),
        (.135, 38.0),
        (.925, 44.0),
        (.98, 66.0),
      ]) {
        _bamboo(b, at * w, top(at * w) + 3 * k, tall * k, push(at, tall));
      }
    case LandKind.ice:
      // Nieve lisa: ni una hierba.
      break;
    case LandKind.desert:
      // Piteras, como en la cala; el suelo es arena.
      for (final (at, size) in const [(.05, 34.0), (.16, 20.0), (.93, 27.0)]) {
        _agave(b, at * w, top(at * w) + 3 * k, size * k);
      }
    case LandKind.jungle || LandKind.tropic:
      _blades(b, r, top, 9, push);
      // Palmas que nacen del suelo y se abren hacia los lados.
      for (final (at, tall, lean) in const [
        (.03, 50.0, -.35),
        (.035, 46.0, .75),
        (.045, 30.0, 1.2),
        (.975, 42.0, .3),
        (.97, 38.0, -.8),
        (.96, 24.0, -1.2),
      ]) {
        _frond(b, at * w, top(at * w) + 4 * k, tall * k, lean, push(at, tall));
      }
    case LandKind.north:
      _blades(b, r, top, 7, push);
      for (final (at, tall) in const [(.02, 40.0), (.1, 24.0), (.97, 34.0)]) {
        _fir(b, at * w, top(at * w) + 5 * k, tall * k, push(at, tall) * .4);
      }
    default:
      _blades(b, r, top, 12, push);
      // Espigas altas a los lados, separadas: maduras, vencen la cabeza.
      for (final (at, tall) in const [
        (.01, 50.0),
        (.045, 41.0),
        (.08, 47.0),
        (.12, 34.0),
        (.16, 38.0),
        (.205, 25.0),
        (.88, 24.0),
        (.92, 35.0),
        (.96, 30.0),
        (.99, 42.0),
      ]) {
        final x = at * w, base = top(x) + 2, length = tall * k;
        final bend = push(at, tall) + (at < .5 ? 4 : -4) * k;
        for (var j = 0.0; j < length; j++) {
          final t = j / length;
          b.put(x + bend * t * t, base - j, 0);
        }
        // Los granos, en espiga, y las barbas solo en la punta.
        final px = x + bend, y = base - length;
        for (var g = 0; g < 6; g++) {
          final gy = y + g * 2.4 * k, gx = px - bend * g * .06;
          final wide = const [1.2, 2.0, 2.6, 2.6, 2.2, 1.4][g] * k;
          b.rect(gx - wide, gy, wide * 2, math.max(1, 1.5 * k), 0);
        }
        b.line(px, y, px + bend * .3, y - 6 * k, 0);
      }
      // Amapolas, con un punto de luz.
      for (final (at, tall) in const [(.29, 13.0), (.335, 9.0), (.83, 11.0)]) {
        final x = at * w + push(at, tall) * .5, y = top(at * w) - tall * k;
        b
          ..line(at * w, top(at * w) + 2, x, y, 0)
          ..disc(x, y, 2.6 * k, 2 * k, 0);
        b.put(x - k, y - k, lerp(.6, .3, s.night));
      }
  }
}

/// Briznas de hierba de hasta [most] de alto.
void _blades(
  ToneBuffer b,
  SceneRandom r,
  double Function(num) top,
  double most,
  double Function(double, double) push,
) {
  final k = b.unit, count = (b.width / k * 1.5).round();
  for (var i = 0; i < count; i++) {
    final x = r.next() * b.width, tall = r.next();
    final length = (3 + tall * tall * most) * k, lean = r.range(-.3, .3);
    final y = top(x) + 2, bend = push(x / b.width, length / k);
    for (var j = 0.0; j < length; j++) {
      final t = j / length;
      b.put(x + (lean * length + bend) * t * t, y - j, 0);
    }
  }
}

/// Cardón de cerca, con los brazos hacia arriba.
void _cactus(ToneBuffer b, double x, double base, double size) {
  final w = size * .13;
  b
    ..rect(x - w / 2, base - size, w, size, 0)
    ..disc(x, base - size, w / 2, w / 2, 0);
  for (final (side, low, high) in const [(-1, .38, .72), (1, .52, .9)]) {
    final arm = x + side * size * .2;
    b
      ..rect(arm - w * .4, base - size * high, w * .8, size * (high - low), 0)
      ..disc(arm, base - size * high, w * .4, w * .4, 0)
      ..rect(
        math.min(x, arm),
        base - size * low - w * .4,
        size * .2,
        w * .8,
        0,
      );
  }
}

/// Copa de tulipán, hoja de parra y racimo, vistos de cerca.
const _tulip = [
  '#..#..#',
  '##.#.##',
  '#######',
  '#######',
  '#######',
  '.#####.',
  '..###..',
];
const _vineLeaf = [
  '....#....',
  '.#.###.#.',
  '.#######.',
  '#########',
  '#########',
  '.#######.',
  '..#####..',
  '...###...',
  '....#....',
];
const _grapes = [
  '...#...',
  '.##.##.',
  '#######',
  '#######',
  '.#####.',
  '.#####.',
  '..###..',
  '..###..',
  '...#...',
];

/// Cepa en espaldera: un tronco retorcido entre dos postes, con los brazos tendidos
/// por el alambre. En invierno, solo sarmientos; las uvas, en verano y en otoño.
void _vine(
  ToneBuffer b,
  SceneState s,
  double x,
  double base,
  double tall,
  double push,
) {
  final k = b.unit, wire = base - tall * k * .72, season = b.land.season;
  final bare = season == Season.winter;
  for (final side in const [-1, 1]) {
    b.rect(
      x + side * 19 * k - k,
      base - tall * k,
      2.2 * k,
      tall * k + 6 * k,
      0,
    );
  }
  for (final y in [wire, if (bare) wire + tall * k * .34]) {
    b.rect(x - 19 * k, y, 38 * k, 1, 0);
  }
  for (var j = 0.0; j < base - wire; j++) {
    final t = j / (base - wire);
    final wave = math.sin(t * 5 + tall) * 1.8 * k;
    final thick = (4.4 - t * 1.6) * k;
    b.rect(x + wave - thick / 2, base - j, thick, 1, 0);
  }
  b.rect(x - 15 * k, wire - k, 30 * k, 2.4 * k, 0);
  if (bare) {
    // Sarmientos cortos y tiesos, uno por yema.
    for (final (dx, up) in const [
      (-14, 7.0),
      (-9, 10.0),
      (-4, 8.0),
      (3, 10.0),
      (8, 7.0),
      (13, 9.0),
    ]) {
      b.line(
        x + dx * k,
        wire,
        x + (dx + dx.sign * 1.6) * k + push,
        wire - up * k,
        0,
      );
    }
    return;
  }
  for (final (dx, dy) in const [
    (-15, -4),
    (-10, -8),
    (-4, -5),
    (2, -8),
    (8, -5),
    (14, -7),
    (-13, 2),
    (13, 2),
  ]) {
    b.bitmap(
      _vineLeaf,
      x + (dx - 4.5) * k + push,
      wire + (dy - 4) * k,
      0,
      k: k,
    );
  }
  if (season == Season.spring) return;
  for (final dx in const [-9, 7]) {
    final gx = x + (dx - 4) * k + push * .5, gy = wire + 2 * k;
    b.bitmap(_grapes, gx, gy, 0, k: k * 1.3);
    if (k < .8) continue;
    // Un brillo por uva.
    for (final (i, j) in const [(1, 3), (4, 3), (3, 5), (6, 5), (4, 8)]) {
      b.put(gx + i * k, gy + j * k, lerp(.6, .3, s.night));
    }
  }
}

/// Caña de bambú: gruesa, partida en nudos y con ramilletes de hojas que cuelgan.
void _bamboo(ToneBuffer b, double x, double base, double size, double push) {
  final k = b.unit, joint = 11 * k;
  final wide = math.max(1.0, (2.8 * k).roundToDouble());
  double at(double j) => x + push * (j / size) * (j / size);
  for (var j = 0.0; j < size; j++) {
    // El nudo es una raya sin pintar: la caña se ve a trozos.
    if (j % joint >= 1 || k < .6) b.rect(at(j), base - j, wide, 1, 0);
  }
  var side = 1;
  for (var j = joint * 2; j < size + joint; j += joint) {
    side = -side;
    final up = math.min(j, size), px = at(up) + wide / 2;
    for (final (reach, drop) in const [(12.0, 1.0), (10.0, 6.0), (6.0, 9.0)]) {
      // Hoja en lanza: ancha en medio y en punta.
      final long = reach * k;
      for (var i = 0.0; i < long; i++) {
        final t = i / long;
        b.rect(
          px + side * i,
          base - up + (t * drop - math.sin(t * math.pi) * 2) * k,
          1,
          math.max(1, math.sin(t * math.pi) * 2.2 * k),
          0,
        );
      }
    }
  }
}

/// Palma: un nervio que se vence y, a los dos lados, hojas finas que cuelgan.
void _frond(
  ToneBuffer b,
  double x,
  double base,
  double size,
  double lean,
  double push,
) {
  final k = b.unit;
  (double, double) at(double t) => (
    x + lean * size * t * t + push * t * t,
    base - size * (t * 1.75 - t * t * .85),
  );
  for (var j = 0.0; j < size * 1.3; j += .5) {
    final t = j / (size * 1.3);
    final (px, py) = at(t);
    b.rect(px, py, math.max(1, (1.8 - t) * k), 1, 0);
  }
  final count = math.max(5, (size / (5.4 * k)).round());
  for (var i = 0; i <= count; i++) {
    final t = .3 + i / count * .7;
    final (px, py) = at(t);
    final long = math.sin((t - .2) / .8 * math.pi * .86) * size * .3 + 2 * k;
    for (final side in const [-1, 1]) {
      b.line(
        px,
        py,
        px + (side * .75 + lean * .5) * long,
        py + (.35 + t * .45) * long,
        0,
      );
    }
  }
}

/// Abeto de cerca, en silueta. Solo se le mueve la punta.
void _fir(ToneBuffer b, double x, double base, double size, double push) {
  for (var y = 0.0; y < size; y++) {
    final t = y / size, layer = (t * 6) % 1;
    final half = (.4 + t * size * .24) * (.42 + layer * .7);
    final lean = push * (1 - t) * (1 - t);
    b.rect(x + lean - half, base - size + y, half * 2, 1, 0);
  }
}

/// La orilla de cerca, en tres planos para que no parezca un recorte: el agua que se
/// oscurece en trama, una mata de hierba a media luz y, delante, el suelo.
void _paintBank(
  ToneBuffer b,
  SceneState s,
  Noise noise,
  double Function(num) top,
) {
  final w = b.width, h = b.height, k = b.unit;
  final roof = const {
    LandKind.city,
    LandKind.desert,
    LandKind.ice,
  }.contains(b.land.kind);
  final back = lerp(.27, .13, s.night);
  for (var x = 0; x < w; x++) {
    final y0 = top(x), side = math.pow((x / w - .5).abs() * 2, 2).toDouble();
    // Menos en el centro, para que el gato se siga distinguiendo.
    final shade = (9 + 24 * side) * k;
    // Hierba tupida: matas anchas con las puntas desiguales, columna a columna.
    final clump = noise.soft(x * 2.4 / k, 150);
    final tip = noise.at((x * 37 / k).floor(), 171);
    final behind = roof
        ? y0
        : y0 - (2 + clump * 9 * (.6 + side * .6) + tip * 4) * k;
    final front = roof ? y0 : y0 - (clump * 2.5 + tip * 3.4) * k;
    for (var y = math.max(0, (y0 - shade - 12 * k).floor()); y < h; y++) {
      final p = y * w + x;
      if (y >= front) {
        b.tones[p] = 0;
      } else if (y >= behind) {
        // Más clara en la punta y perdiéndose hacia abajo.
        final t = (y - behind) / math.max(1, front - behind);
        b.tones[p] = back * (1 - t * .7);
      } else {
        final near = 1 - ((behind - y) / shade).clamp(0.0, 1.0);
        b.tones[p] *= 1 - near * near * (.35 + side * .35);
      }
    }
  }
}

/// Cuánto baja, en celdas, al echarse.
const _lying = 12;

/// Echado y apoyado en la roca, que cae hacia los lados. Al respirar solo sube el
/// lomo: la cabeza y la panza no se mueven.
void _paintLying(
  ToneBuffer b,
  double cx,
  double y,
  double c, {
  required bool breath,
}) {
  if (breath) b.bitmap(_catBack, cx, y - 1, 0, k: c);
  b
    ..bitmap(_catAsleep, cx, y, 0, k: c)
    ..disc(cx + 10.5 * c, y + 10.5 * c, 11 * c, 3.5 * c, 0);
}

/// Un filo de luz en el lado del gato que da al sol o a la luna.
void _rimLight(ToneBuffer b, SceneState s, double cx, double y, double c) {
  final glow = b.round ? null : orbGlow(b, s);
  if (glow == null) return;
  // Se apaga al pasar por detrás, para cambiar de lado sin saltos.
  final aside = math.min(1, (glow.x - cx - 7 * c).abs() / (14 * c));
  final power = lightPower(glow) * lerp(1, .6, s.night) * aside;
  if (power < .1) return;
  final side = glow.x > cx + 7 * c ? 1 : -1;
  final x0 = math.max(1, (cx - 2 * c).floor());
  final x1 = math.min(b.width - 2, (cx + 24 * c).ceil());
  final y0 = math.max(1, (y - 6 * c).floor());
  final y1 = math.min(b.height - 1, (y + 19 * c).ceil());
  final t = b.tones, w = b.width;
  final lit = <int>[
    for (var j = y0; j < y1; j++)
      for (var i = x0; i <= x1; i++)
        if (t[j * w + i] == 0 &&
            t[j * w + i - side] == 0 &&
            t[j * w + i + side] > 0)
          j * w + i,
  ];
  for (final p in lit) {
    b.set(p, .62 * power);
  }
}

/// El gato, con la esquina en [cx], [top] y a escala [c].
void paintCat(
  ToneBuffer b,
  SceneState s,
  double seconds,
  double cx,
  double top,
  double c,
  CatPlay? play,
) {
  play
    ?..left = cx
    ..top = top
    ..scale = c;
  final light = lerp(.8, 1, s.night), wet = s.rain > .4;
  final shelter = play == null
      ? 0.0
      : smoothstep(.3, .7, s.rain) * (1 - smoothstep(.1, .6, s.storm));
  final turn =
      play?.umbrellaTurn(seconds, open: shelter, gusty: s.gust > .1) ?? 0;
  if (play != null &&
      play.asleep(night: s.night > .5, wet: wet || s.snow > .4)) {
    final y = top + _lying * c;
    _paintLying(b, cx, y, c, breath: seconds % 3.4 > 1.7);
    b
      ..rect(cx + c, y + 6 * c, 2 * c, 1, light)
      ..rect(cx + 5 * c, y + 6 * c, 2 * c, 1, light);
    for (var i = 0; i < 2; i++) {
      final t = (seconds / 3.4 + i / 2) % 1;
      if (t > .85) continue;
      final zx = (cx + (1 - t * 5) * c).round();
      final zy = (y - (4 + t * 15) * c).round();
      // Sobre la luna, oscura y sin borde: clara no se lee.
      if (_glow(b, zx, zy) > .6) {
        b.bitmap(_zed, zx, zy, 0);
      } else {
        _sticker(b, _zed, zx, zy, 1);
      }
    }
    return;
  }
  final y = top - (play?.lift ?? 0) * c, petted = play?.petted ?? false;
  final free = play != null && !petted && !play.visible;
  if (free && s.heat > .5 && !wet) {
    _paintFlop(b, seconds, cx, top, c, light, still: play.still);
    return;
  }
  // En la tormenta el susto va con el rayo, que cae cada siete segundos.
  final scared = free && s.storm > .5;
  final bolt = play?.still ?? false ? 3.0 : seconds % 7;
  if (scared && bolt < _hop.$2 || scared && bolt >= _hop.$2 && bolt < _out) {
    _paintScared(b, s, bolt, cx, top, c);
    return;
  }
  // El paraguas, que la racha vuelve del revés.
  final flip = 1 - 2 * (smoothstep(9, 9.3, turn) - smoothstep(12, 12.4, turn));
  if (shelter > .02) _paintUmbrella(b, s, seconds, cx, y, c, shelter, flip);
  final soaked = wet && (shelter < .5 || flip < 0 || petted || turn > 12);
  if (free && s.snow > .4 && s.freeze > .2) {
    _paintSnowman(b, s, cx - 7 * c, top + 22 * c, c);
  }
  // La mariposa que se le posa en la cabeza.
  final visit =
      free &&
          !play.still &&
          s.fair > .5 &&
          s.night < .3 &&
          s.mask < .5 &&
          s.smog < .5
      ? seconds % 30
      : 0.0;
  final landed = visit > 8 && visit < 14;
  // Cada pocos segundos gira la cabeza o sacude una oreja.
  final look =
      play?.look ??
      switch (landed ? 0 : seconds % 13) {
        > 6 && < 8.5 => -1,
        > 10 && < 11.2 => 1,
        _ => 0,
      };
  final twitch = !landed && seconds % 5.3 > 5.05;
  final head = play != null && soaked
      ? _catWet
      : twitch
      ? _catTwitch
      : _catHead;
  final shake = soaked && play != null
      ? _shakeAge(play, scared ? bolt - _out : turn - 12.4)
      : null;
  // La cabeza y el cuerpo, cada uno hacia un lado.
  final jolt = shake == null || shake > _shakeTime
      ? 0.0
      : math.sin(shake * 38) * math.sin(shake / _shakeTime * math.pi) * c;
  // Con polen, cada ocho segundos echa la cabeza atrás y estornuda.
  final sneeze =
      play != null &&
          s.pollen > .5 &&
          !wet &&
          !petted &&
          !play.still &&
          !play.visible &&
          !(visit > 5 && visit < 17)
      ? seconds % 8
      : 8.0;
  final (back, nod) = _sneezePose(sneeze);
  // Con mucho frío tirita a ratos.
  final shiver = free && s.freeze > .5 && !play.still && seconds % 4 < 1.6
      ? ((seconds * 16).floor().isEven ? .5 : -.5) * c
      : 0.0;
  final hx = cx + (look * c + jolt * 2.4 + back * c + shiver).round();
  final hy = y + (nod * c).round();
  // La mascarilla va justo debajo de los ojos.
  final eyes = play != null && s.mask > .5 ? 3.8 : 5;
  // Al saltar se estira: las patas de atrás no dejan la roca.
  if (y < top) b.bitmap(_cat.sublist(9), cx, top + (9 * c).round(), 0, k: c);
  b
    ..bitmap(
      _cat.sublist(9),
      cx - jolt - shiver * .6,
      y + (9 * c).round(),
      0,
      k: c,
    )
    ..bitmap(head, hx, hy, 0, k: c);
  // El cuello, si la cabeza se separa del cuerpo.
  if (nod < 0) b.rect(cx + 3 * c, y + 7 * c, 7 * c, 3 * c, 0);
  // La cola se mece, con la punta más suelta y con retraso. Con mimos, más.
  final swing = seconds * 1.3 + math.sin(seconds * .4);
  final wide = 3.2 + (petted ? math.sin(play!.petting * math.pi) * 3 : 0);
  for (var j = 0.0; j < 1; j += .05) {
    final a = j * 2.4;
    b.rect(
      cx +
          (13 + math.sin(a) * 9 + math.sin(swing - j * 1.8) * wide * j * j) * c,
      y + (20 - j * 14) * c,
      math.max(1, 2.4 * c),
      math.max(1, 2 * c),
      0,
    );
  }
  if (play != null && (s.chill > .7 || s.snow > .4)) {
    // Bufanda, con la punta al viento. Clara: a media luz se confunde con el mar.
    const wool = .75, fold = .5;
    final flap = math.sin(seconds * 3) * (.5 + windForce(s.wind) * 1.5);
    b
      ..rect(cx + 2 * c, y + 8.6 * c, 9 * c, 1.6 * c, wool)
      // La vuelta de abajo, en sombra y más corta: rodea el cuello.
      ..rect(cx + 2.8 * c, y + 10.2 * c, 7.4 * c, 1.2 * c, fold)
      ..rect(cx + 7.6 * c, y + 9.4 * c, 2.8 * c, 2.4 * c, wool)
      ..rect(cx + (7.8 + flap * .4) * c, y + 11.8 * c, 2.4 * c, 2 * c, fold)
      ..rect(cx + (7.8 + flap) * c, y + 13.8 * c, 2.4 * c, 2 * c, wool);
  }
  if (petted) {
    final t = play!.petting;
    for (final eye in const [3, 7]) {
      b.bitmap(_happy, hx + eye * c, y + eyes * c, light);
    }
    _sticker(
      b,
      _heart,
      cx + (4 + math.sin(t * 7)) * c,
      y - (6 + t * 12) * c,
      1,
    );
  } else if (sneeze > .35 && sneeze < _sneezeTime) {
    // Con los ojos apretados.
    for (final eye in const [3, 7]) {
      b.bitmap(_happy, hx + eye * c, hy + (eyes - .5) * c, light);
    }
  } else if (s.night > .4 && seconds % 4.7 < 4.5) {
    // De noche se le ven los ojos, y parpadea.
    b
      ..rect(hx + 3.4 * c, hy + eyes * c, 1.6 * c, 1.6 * c, 1)
      ..rect(hx + 7.8 * c, hy + eyes * c, 1.6 * c, 1.6 * c, 1);
  }
  _paintHat(b, s, hx, hy, c, shelter);
  if (play != null && s.mask > .5) _paintMask(b, s, hx, hy, c);
  if (shake != null) _paintSplash(b, shake, cx, y, c);
  if (free && s.freeze > .5) _paintBreath(b, seconds, hx, hy, c);
  if (visit > 5 && visit < 17) {
    // Llega dando tumbos, se posa y se va por el otro lado.
    final away = landed
        ? 0.0
        : visit <= 8
        ? 1 - smoothstep(5, 8, visit)
        : smoothstep(14, 17, visit);
    final side = visit <= 8 ? -1 : 1;
    final bx = hx + 6 * c + away * (side * 34 + math.sin(seconds * 5) * 4) * c;
    final by = hy - .4 * c - away * (22 + math.sin(seconds * 7) * 4) * c;
    final beat = seconds * (landed ? 1.5 : 7);
    _butterfly(b, beat.floor() % 2, bx, by);
  }
  // Con mascarilla no sale nada.
  if (sneeze > _sneezeAt && s.mask <= .5) {
    _paintSneeze(b, sneeze - _sneezeAt, hx, hy, c);
  }
  final reach = play?.reach ?? 0;
  if (reach > 0) {
    // La pata, del hombro a la lucecita.
    for (var j = 0.0; j <= 1; j += .08) {
      final d = j * reach * 12 * c, r = (j > .85 ? 1.9 : 1.4) * c;
      b.disc(
        cx + (play!.aimX < 0 ? 4 : 8) * c + play.aimX * d,
        y + 12 * c + play.aimY * d,
        r,
        r,
        0,
      );
    }
  }
}

/// Gorro de Navidad, de fiesta o corona, entre las orejas. Bajo el paraguas no cabe.
void _paintHat(
  ToneBuffer b,
  SceneState s,
  double hx,
  double hy,
  double c,
  double shelter,
) {
  if (s.dress < .5 || shelter > .02) return;
  final (rows, up) = s.has(Decor.santaHat)
      ? (_santaHat, 6.5)
      : s.has(Decor.partyHat)
      ? (_partyHat, 4.0)
      : s.has(Decor.crown)
      ? (_crown, 1.0)
      : (const <String>[], 0.0);
  if (rows.isEmpty) return;
  final light = lerp(1, .85, s.night);
  // La tela del de Navidad, de un color liso: con trama se confunde con el mar.
  final plain = s.has(Decor.santaHat);
  final w = rows.first.length * c, h = rows.length * c;
  final x0 = (hx + 6.5 * c - w / 2).round(), y0 = (hy - up * c).round();
  final sun = landLook(b, s, orbGlow(b, s)).light;
  int cell(int i, int j) {
    if (i < 0 || j < 0 || i >= w.round() || j >= h.round()) return 46;
    final row = rows[math.min(rows.length - 1, j ~/ c)];
    return row.codeUnitAt(math.min(row.length - 1, i ~/ c));
  }

  for (var j = -1; j <= h.round(); j++) {
    for (var i = -1; i <= w.round(); i++) {
      final code = cell(i, j);
      if (code == 46) {
        final edge = [
          cell(i - 1, j),
          cell(i + 1, j),
          cell(i, j - 1),
          cell(i, j + 1),
        ].any((c) => c != 46);
        if (edge) b.put(x0 + i, y0 + j, 0);
      } else {
        // Con volumen: más claro hacia la luz y arriba.
        final u = (i + .5) / w * 2 - 1, v = (j + .5) / h;
        final shade = relight(sun, hx, hy, u * .45, .2 - v * .45, b.span);
        final tone = code == 35 ? math.max(.82, .96 + shade) : .3 + shade;
        b.put(
          x0 + i,
          y0 + j,
          plain && code != 35
              ? (code == 104 ? .5 : .25)
              : tone.clamp(.06, 1.0) * light,
        );
      }
    }
  }
}

/// Lo claro con `#`, lo que está a media luz con `o` y su lado iluminado con `h`.
///
/// El de Navidad se ciñe a la frente; las orejas asoman a los lados y la punta cae a la
/// derecha, por fuera.
const _santaHat = [
  '.....ooo......',
  '....hooooo....',
  '...hhoooooo...',
  '...hooooooo...',
  '...hoooo.ooo..',
  '..hoooo...###.',
  '..hoooo...###.',
  '..hooooo......',
  '.##########...',
  '.###########..',
  '.##......###..',
];
const _partyHat = [
  '...#...',
  '...o...',
  '..#oo..',
  '..oo#..',
  '.o#ooo.',
  '.ooo#o.',
  'o#ooooo',
];
const _crown = ['#..#..#', '##.#.##', '#######', '#o#o#o#'];

/// Cuándo suelta el estornudo y cuándo vuelve a su postura, en segundos.
const _sneezeAt = 1.0, _sneezeTime = 1.7;

/// Cuánto se va la cabeza a un lado y arriba o abajo, en celdas.
(double, double) _sneezePose(double age) {
  if (age >= _sneezeTime) return (0, 0);
  if (age < _sneezeAt) {
    // Toma aire a tirones: a, a, a...
    final t = age / _sneezeAt, hitch = math.sin(age * 19) * .5;
    return ((t * 2.2 + hitch * t), -(t * 2.4 + hitch * t));
  }
  // ...chís, de golpe, y se recompone.
  final t = (age - _sneezeAt) / (_sneezeTime - _sneezeAt);
  final hit = 1 - t * t;
  return (-3.4 * hit, 2.2 * hit);
}

/// La nubecilla del estornudo, hacia la izquierda.
void _paintSneeze(ToneBuffer b, double age, double hx, double hy, double c) {
  if (age > .7) return;
  for (final edge in const [1, 0]) {
    for (var i = 0; i < 14; i++) {
      // Repartidas sin formar filas.
      final a = i * .7549 % 1, d = i * .5698 % 1, life = .35 + a * .35;
      if (age > life) continue;
      final out = 1 - math.pow(1 - age / life, 2);
      final px = (hx + (2 - out * (5 + a * 15)) * c).round();
      final py = (hy + (6.5 + (d - .5) * out * 15 + age * age * 9) * c).round();
      final size = math.max(1, (d > .5 ? 1.4 : .8) * c).round();
      b
        ..rect(px - edge, py, size + edge * 2, size, 1.0 - edge)
        ..rect(px, py - edge, size, size + edge * 2, 1.0 - edge);
    }
  }
}

/// Mascarilla con sus gomas y dos pliegues.
void _paintMask(ToneBuffer b, SceneState s, double hx, double hy, double c) {
  final tone = lerp(.95, .78, s.night), line = math.max(1, .7 * c);
  b
    ..rect(hx + c, hy + 5.8 * c, 11 * c, line, tone)
    ..rect(hx + 2.6 * c, hy + 5.8 * c, 7.8 * c, 3 * c, tone)
    ..rect(hx + 3.6 * c, hy + 8.4 * c, 5.8 * c, 1.2 * c, tone)
    ..rect(hx + 3.6 * c, hy + 7.2 * c, 5.8 * c, line, tone - .35);
}

/// Lo que dura la sacudida y lo que tardan en caer las últimas gotas, en segundos.
const _shakeTime = 1.0, _splashTime = 1.6;

/// Cuánto hace que el gato mojado empezó a sacudirse: al acariciarlo o, si no juega,
/// [since] que dejó de mojarse. `null` si no toca.
double? _shakeAge(CatPlay play, double since) {
  final age = play.petted
      ? play.petting * 1.8
      : play.still || play.visible
      ? _splashTime
      : since;
  return age >= 0 && age < _splashTime ? age : null;
}

/// Tras el rayo: hasta cuándo está en el aire y hasta cuándo quieto; y cuándo vuelve
/// a salir, en segundos.
const _hop = (.35, 1.1), _out = 5.2;

/// El salto con el rayo y, después, tras la roca con los ojos asomando.
void _paintScared(
  ToneBuffer b,
  SceneState s,
  double age,
  double cx,
  double top,
  double c,
) {
  final up = age < _hop.$1 ? math.sin(age / _hop.$1 * math.pi) * 5 : 0.0;
  // Baja deprisa y sube despacio. La roca es de su color: basta con hundirlo.
  final down =
      14 *
      smoothstep(_hop.$2, _hop.$2 + .3, age) *
      (1 - smoothstep(_out - .8, _out, age));
  final y = top + ((down - up) * c).round();
  // Al saltar se estira: las patas de atrás no dejan la roca.
  if (up > 0) b.bitmap(_cat.sublist(9), cx, top + (9 * c).round(), 0, k: c);
  b.bitmap(_catHead, cx, y, 0, k: c);
  if (down < 13) {
    b.bitmap(
      _cat.sublist(9, math.max(10, 22 - down.floor())),
      cx,
      y + (9 * c).round(),
      0,
      k: c,
    );
  }
  if (down < 6) {
    // La cola, tiesa y ahuecada.
    for (var j = 0.0; j <= 1; j += .06) {
      final fat = (1.1 + math.sin(j * math.pi) * 1.5) * c;
      b.disc(
        cx + (13 + math.sin(j * 1.9) * 4) * c,
        y + (19 - j * 15) * c,
        fat,
        fat,
        0,
      );
    }
  }
  if (age % 1.9 < .12) return;
  final eye = lerp(.95, 1, s.night);
  b
    ..rect(cx + 3.4 * c, y + 5 * c, 1.6 * c, 1.6 * c, eye)
    ..rect(cx + 7.8 * c, y + 5 * c, 1.6 * c, 1.6 * c, eye);
}

/// Paraguas de gajos, abombado y con la luz de su lado. Con [open], de 0 a 1, asoma
/// cerrado por detrás de Cala y después se le separan las varillas; [flip] es 1
/// del derecho y -1 del revés. Se inclina hacia donde viene la lluvia y se mece.
void _paintUmbrella(
  ToneBuffer b,
  SceneState s,
  double seconds,
  double cx,
  double y,
  double c,
  double open,
  double flip,
) {
  final force = windForce(s.wind);
  final tilt =
      .05 -
      force * .13 * s.blow +
      math.sin(seconds * 1.4) * (.035 + force * .05);
  final cos = math.cos(tilt), sin = math.sin(tilt);
  // Gira sobre la pata que lo sujeta, detrás del gato.
  final raised = smoothstep(0, .35, open), spread = smoothstep(.3, .9, open);
  final px = cx + 6.5 * c, py = y + (8 + (1 - raised) * 17) * c;
  // Cerrado es largo y estrecho; al abrirse, la punta no se mueve y el borde sube.
  final half = lerp(2.4, 12, spread) * c, long = lerp(14, 8.5, spread) * c;
  final tall = long * math.max(.12, flip.abs()), low = 18 * c - long;
  // Del revés, el centro baja y el borde queda por encima, como una copa.
  final rim = low + (flip < 0 ? tall : 0), apex = low + tall;
  (double, double) at(double u, double v) =>
      (px + u * cos + v * sin, py + u * sin - v * cos);
  for (var v = 0.0; v < (flip < 0 ? low : apex + 1.8 * c); v += .5) {
    final (x, yy) = at(0, v);
    b.rect(x - .4 * c, yy, math.max(1, .9 * c), 1, 0);
  }
  final glow = orbGlow(b, s);
  final side = glow == null ? .3 : sideLight(b, glow.x, 1, px);
  final dim = lerp(1, .72, s.night);
  double? tone(double dx, double dy) {
    final u = (dx * cos + dy * sin) / half;
    final h = (dx * sin - dy * cos - rim) / tall * (flip < 0 ? -1 : 1);
    if (u.abs() >= 1 || h > math.sqrt(1 - u * u)) return null;
    // El borde hace ondas: baja en cada varilla.
    final wide = math.sqrt(math.max(.02, 1 - h * h));
    final turn = math.asin((u / wide).clamp(-1.0, 1.0)) / math.pi + .5;
    final gore = turn * 5 % 1, fold = math.sin(gore * math.pi);
    final hem = math.asin(u) / math.pi + .5;
    if (h < math.sin(hem * 5 % 1 * math.pi) * .2) return null;
    final lit = .5 + u * side * .4 + h * .5;
    // Del revés se ve por dentro, en sombra.
    final cloth = (flip < 0 ? .3 : .42) + lit * .55 + (fold - .7) * .3;
    return cloth.clamp(.2, 1.0) * dim;
  }

  final reach = (half + 2).ceil(), top = (apex + 3 * c).ceil();
  for (final edge in const [true, false]) {
    for (var j = -top; j <= 3.5 * c - low; j++) {
      for (var i = -reach - top ~/ 3; i <= reach + top ~/ 3; i++) {
        final t = tone(i + .5, j + .5);
        if (t == null) continue;
        final x = px.round() + i, yy = py.round() + j;
        if (edge) {
          b
            ..rect(x - 1, yy, 3, 1, 0)
            ..rect(x, yy - 1, 1, 3, 0);
        } else {
          b.put(x, yy, t);
        }
      }
    }
  }
  if (flip < .9 || open < .9) return;
  // Gotas que rebotan en la tela y otras que escurren por el borde.
  for (var i = 0; i < 5; i++) {
    final t = seconds * 1.9 + i * .37, age = t % 1;
    final u = ((t.floor() * .618 + i * .377) % 1 - .5) * 1.7;
    if (age < .45) {
      final (x, yy) = at(u * half, rim + tall * math.sqrt(1 - u * u));
      final out = (1 + age * 7) * c;
      final up = (1.2 + age * 9 - age * age * 20) * c;
      b
        ..put(x - out, yy - up, 1)
        ..put(x + out, yy - up, 1);
    }
  }
  for (final (u, late) in const [(-1.0, 0.0), (1.0, .55)]) {
    final age = (seconds * .8 + late) % 1;
    final (x, yy) = at(u * half, rim);
    b.rect(x, yy + age * age * 16 * c, 1, math.max(1, 1.5 * c), 1);
  }
}

/// Tumbado, abanicándose con la cola.
void _paintFlop(
  ToneBuffer b,
  double seconds,
  double cx,
  double top,
  double c,
  double light, {
  required bool still,
}) {
  final y = top + _lying * c;
  _paintLying(b, cx, y, c, breath: seconds % 2.2 > 1.1);
  b
    ..rect(cx + c, y + 6 * c, 2 * c, 1, light)
    ..rect(cx + 5 * c, y + 6 * c, 2 * c, 1, light);
  final wave = still ? 0.0 : math.sin(seconds * 5) * 3;
  for (var j = 0.0; j <= 1; j += .06) {
    b.rect(
      cx + (17 + math.sin(j * 2.4) * 3 - j * j * 4 + wave * j * j) * c,
      y + (7 - j * 14) * c,
      2 * c,
      1.4 * c,
      0,
    );
  }
  _paintFan(b, cx + (17 + wave) * c, y - 6.5 * c, c, wave * .16, light);
}

/// Abanico abierto con sus pliegues, uno a la luz y otro en sombra. Gira [turn].
void _paintFan(
  ToneBuffer b,
  double x,
  double y,
  double c,
  double turn,
  double light,
) {
  final size = 7.5 * c, reach = size.ceil() + 1;
  for (final edge in const [true, false]) {
    for (var j = -reach; j <= reach; j++) {
      for (var i = -reach; i <= reach; i++) {
        final d = math.sqrt(i * i + j * j), a = math.atan2(i, -j) - turn;
        final grow = edge ? 1.0 : 0.0;
        if (d > size + grow || a.abs() > 1.15 + (edge ? 1 / (d + 1) : 0)) {
          continue;
        }
        final fold = ((a + 1.15) / 2.3 * 7).floor().isEven;
        b.put(
          x.round() + i,
          y.round() + j,
          edge || d < 1.6 * c
              ? 0
              : fold
              ? light
              : light * .55,
        );
      }
    }
  }
}

/// Muñeco de nieve: dos bolas y dos ojos. Crece con las horas y se deshace hacia la
/// medianoche.
void _paintSnowman(ToneBuffer b, SceneState s, double x, double y, double c) {
  final grow =
      smoothstep(-6, 19, s.hour) *
      (1 - smoothstep(22, 23.8, s.hour)) *
      smoothstep(.4, .9, s.snow);
  if (grow < .15) return;
  final r = 4.6 * c * grow, h = 3.2 * c * grow;
  final face = y - r * 1.7 - h * .7, belly = y - r * .8;
  final glow = orbGlow(b, s);
  final side = glow == null ? 0.0 : sideLight(b, glow.x, 1, x);
  b
    ..disc(x, belly, r + 1, r + 1, 0)
    ..disc(x, face, h + 1, h + 1, 0);
  _snowball(b, s, x, belly, r, side);
  _snowball(b, s, x, face, h, side);
  // Que se asiente en la roca.
  b.rect(x - r - 2, y + r * .1, r * 2 + 4, r + 2, 0);
  final eye = math.max(1, (c * grow).round());
  b
    ..rect((x - h * .4).round() - eye ~/ 2, face - h * .2, eye, eye, 0)
    ..rect((x + h * .4).round() - eye ~/ 2, face - h * .2, eye, eye, 0);
}

/// Una bola con la sombra abajo y hacia el lado contrario de la luz, que está a la
/// derecha si [side] es positivo. La trama la hace el tono intermedio.
void _snowball(
  ToneBuffer b,
  SceneState s,
  double cx,
  double cy,
  double r,
  double side,
) {
  final light = lerp(1, .85, s.night), shade = lerp(.42, .3, s.night);
  for (var y = (cy - r).floor(); y <= cy + r; y++) {
    for (var x = (cx - r).floor(); x <= cx + r; x++) {
      final dx = (x + .5 - cx) / r, dy = (y + .5 - cy) / r;
      if (dx * dx + dy * dy > 1) continue;
      final dark = smoothstep(0, 1, dy * .75 - dx * side * .7);
      b.put(x, y, lerp(light, shade, dark));
    }
  }
}

/// El vaho: dos motas que salen por la izquierda, suben y se van.
void _paintBreath(
  ToneBuffer b,
  double seconds,
  double hx,
  double hy,
  double c,
) {
  final t = seconds % 3.2 / 1.8;
  for (var i = 0; i < 2; i++) {
    final age = t - i * .22;
    if (age <= 0 || age > .8) continue;
    final size = math.max(1, (age < .4 ? 1 : 2) * c);
    b.rect(hx - (2 + age * 8) * c, hy + (6 - age * 5) * c, size, size, .85);
  }
}

/// Las gotas que suelta al sacudirse: salen a los dos lados y caen en arco.
void _paintSplash(ToneBuffer b, double age, double cx, double y, double c) {
  const drops = 18;
  // Primero el borde oscuro de todas, para que se vean sobre el claro.
  for (final edge in const [1, 0]) {
    for (var i = 0; i < drops; i++) {
      final t = age - i / drops * _shakeTime;
      if (t < 0 || t > .6) continue;
      final a = i * .618 % 1, d = i * .377 % 1, side = i.isEven ? 1 : -1;
      final px = (cx + (6 + side * (8 + (18 + a * 24) * t)) * c).round();
      final py = (y + (2 + d * 7 - (20 + a * 18) * t + 62 * t * t) * c).round();
      final size = math.max(1, (a > .4 ? 2 : 1.2) * c).round();
      b
        ..rect(px - edge, py, size + edge * 2, size, 1.0 - edge)
        ..rect(px, py - edge, size, size + edge * 2, 1.0 - edge);
    }
  }
}

/// La mariposa que persigue; de noche, con un resplandor.
void paintLure(ToneBuffer b, SceneState s, double seconds, CatPlay play) {
  // De noche lleva su propia luz.
  if (s.night >= .5) {
    for (var j = -10; j <= 10; j++) {
      for (var i = -10; i <= 10; i++) {
        final d = math.sqrt(i * i + j * j) / 11;
        if (d < 1) b.add(play.x + i, play.y - 1 + j, (1 - d) * .4);
      }
    }
  }
  _butterfly(b, (seconds * 7).floor() % 2, play.x, play.y);
}

/// La mariposa, con el cuerpo en [x], [y].
void _butterfly(ToneBuffer b, int beat, num x, num y) {
  final px = x.round() - 5, py = y.round() - 5, rows = _wings[beat];
  _sticker(b, rows, px, py, 1);
  for (final (j, row) in rows.indexed) {
    for (var i = 0; i < row.length; i++) {
      if (row[i] == 'o') b.put(px + i, py + j, .45);
    }
  }
  // El cuerpo y las antenas.
  b
    ..rect(px + 5, py, 1, 8, 0)
    ..put(px + 4, py - 1, 0)
    ..put(px + 6, py - 1, 0)
    ..put(px + 3, py - 2, 0)
    ..put(px + 7, py - 2, 0);
}

/// Dibujo claro con borde oscuro, para que se vea sobre cualquier fondo.
/// Lo claro que es, de media, el fondo donde va una letra.
double _glow(ToneBuffer b, int x, int y) {
  var sum = 0.0, count = 0;
  for (var j = math.max(0, y); j < math.min(b.height, y + 5); j++) {
    for (var i = math.max(0, x); i < math.min(b.width, x + 5); i++) {
      sum += b.tones[j * b.width + i];
      count++;
    }
  }
  return count == 0 ? 0 : sum / count;
}

void _sticker(ToneBuffer b, List<String> rows, num x, num y, double tone) {
  final px = x.round(), py = y.round();
  for (final (i, j) in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
    b.bitmap(rows, px + i, py + j, 0);
  }
  b.bitmap(rows, px, py, tone);
}

/// Lo que empuja el viento, de 0 con calma (menos de 5 km/h) a 1 con 50 km/h o más.
double windForce(double kmh) =>
    math.pow(((kmh - 5) / 45).clamp(0.0, 1.0), .6).toDouble();

/// Pita: hojas en abanico, gruesas abajo y acabadas en punta.
void _agave(ToneBuffer b, double x, double y, double size) {
  for (var q = -6; q <= 6; q++) {
    final a = q / 6 * 1.25, length = size * (1 - (q / 6).abs() * .22);
    for (var j = 0.0; j < length; j++) {
      final t = j / length;
      final px = x + math.sin(a * (.75 + t * .4)) * j;
      final half = (1 - t) * size * .075;
      b.rect(px - half, y - math.cos(a * .8) * j, half * 2 + 1, 1, 0);
    }
  }
}

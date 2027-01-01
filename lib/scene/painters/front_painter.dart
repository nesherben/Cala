import 'dart:math' as math;
import 'dart:typed_data';

import '../cat_play.dart';
import '../dither.dart';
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

/// Cala de cerca, para su widget: la misma silueta que en la app ([_cat]), una vez y
/// media mayor y en celdas enteras. Si cambia una, cambia la otra.
const _nearHead = [
  '..#.............#.',
  '..##...........##.',
  '..###.........###.',
  '..####.......####.',
  '..###############.',
  '..###############.',
  '.#################',
  '.#################',
  '.#################',
  '.#################',
  '.#################',
  '.#################',
  '..###############.',
  '..###############.',
];

/// De cerca, con una oreja agachada.
const _nearTwitch = [
  '..#...............',
  '..##..............',
  '..###.............',
  '..####......#####.',
  '..###############.',
  '..###############.',
  '.#################',
  '.#################',
  '.#################',
  '.#################',
  '.#################',
  '.#################',
  '..###############.',
  '..###############.',
];

/// De cerca, con las orejas gachas.
const _nearWet = [
  '..................',
  '..................',
  '..................',
  '.###...........###',
  '.######.....######',
  '.#################',
  '.#################',
  '.#################',
  '.#################',
  '.#################',
  '.#################',
  '.#################',
  '..###############.',
  '..###############.',
];

/// De cerca, el cuerpo.
const _nearBody = [
  '....###########............',
  '....###########............',
  '....############...........',
  '....##############.........',
  '...###############.........',
  '...################........',
  '...##################......',
  '...##################......',
  '...###################.....',
  '...#####################...',
  '...#####################...',
  '...#####################...',
  '...#####################...',
  '...#######################.',
  '...#######################.',
  '...#######################.',
  '...#######################.',
  '...#######################.',
  '...#####.#################.',
  '...#####.################..',
];

/// De cerca, hecho un ovillo.
const _nearAsleep = [
  '.................######.......',
  '...............##########.....',
  '.............##############...',
  '..#.......#.################..',
  '..##.....##.#################.',
  '..###...###.#################.',
  '.############################.',
  '##############################',
  '##############################',
  '##############################',
  '##############################',
  '##############################',
  '##############################',
  '.#############################',
  '...##########################.',
];

/// De cerca, el lomo, para respirar.
const _nearBack = [
  '.................######.......',
  '...............##########.....',
  '.............##############...',
  '............################..',
  '............#################.',
  '............#################.',
  '............#################.',
];

/// En los widgets pequeños: encogido, el dibujo grande era un bulto con la cola suelta.
const _tinyCat = [
  '.#....#.......',
  '.##..##.......',
  '.######.......',
  '########......',
  '########......',
  '########......',
  '.######....##.',
  '..####......##',
  '.######.....##',
  '.#######....##',
  '.########..##.',
  '.############.',
  '.###########..',
  '.##########...',
  '.##########...',
];

/// Cala en pequeño, con las patas metidas en la roca que empieza en [ground].
void _paintTinyCat(ToneBuffer b, SceneState s, double cx, double ground) {
  final x = cx.roundToDouble();
  // En una tira muy baja se hunde en la roca antes que perder las orejas.
  final y = math.max(2.0, ground.roundToDouble() - _tinyCat.length + 1);
  b.bitmap(_tinyCat, x, y, 0);
  if (s.night > .4) {
    // De noche, un filo de luna para que no se pierda en lo oscuro, y los ojos.
    for (var i = 0; i < _tinyCat.first.length; i++) {
      final j = _tinyCat.indexWhere((row) => row[i] == '#');
      if (j >= 0) b.put(x + i, y + j, .5);
    }
    b
      ..rect(x + 2, y + 4, 1, 1, 1)
      ..rect(x + 5, y + 4, 1, 1, 1);
  }
  if (!_santa(s)) return _paintHat(b, s, x - .6, y, .66, 0);
  // El de Navidad, en tonos lisos: ribete y pompón claros.
  b
    ..bitmap(const ['..###..', '.#####.', '.######', '#######'], x, y - 2, .25)
    ..rect(x, y + 2, 8, 1, 1)
    ..rect(x + 6, y - 2, 2, 2, 1);
}

/// Ojo cerrado de gusto, corazón y zeta. Siempre a su tamaño.
const _happy = ['.#.', '#.#'];
const _heart = ['.#.#.', '#####', '#####', '.###.', '..#..'];
const _zed = ['#####', '...#.', '..#..', '.#...', '#####'];

/// La mariposa, en celdas enteras: `#` es el ala a la luz, `o` la de sombra y `x` el
/// cuerpo. Con las alas abiertas y cerradas; la última fila es la que se posa.
const _butterfly = [
  ['##...oo', '###xooo', '..#xo..', '.##xoo.'],
  ['.#...o.', '.##xoo.', '..#xo..', '..#xo..'],
];

/// Donde Cala mide menos, como en un fondo de puntos gordos: no se encoge, se simplifica.
const _tinyButterfly = [
  ['#...o', '##xoo', '.#xo.'],
  ['.#.o.', '.#xo.', '..x..'],
];

/// Gota y copo, en puntos finos.
const _drop = [
  '....#....',
  '....#....',
  '...##+...',
  '...##+...',
  '..####+..',
  '.##o##++.',
  '.#o###++.',
  '.#o###++.',
  '.######+.',
  '..###++..',
];
const _flake = [
  '.....#.....',
  '..#..#..#..',
  '.##..#..##.',
  '...#.#.#...',
  '....###....',
  '###########',
  '....###....',
  '...#.#.#...',
  '.##..#..##.',
  '..#..#..#..',
  '.....#.....',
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
  (_banks[b] ??= _Bank(b, noise, top)).paint(b, s);
  if (b.land.kind != LandKind.cove) {
    _paintNear(b, s, noise, seconds, top);
    _paintSeat(b, s, noise, seconds, play);
    return;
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
    // Que no asome el mar entre el gato y la roca, ni bajo las ancas en la chimenea.
    ..rect(cx + 2 * k, cy - 5 * k, 20 * k, 7 * k, 0)
    ..rect(cx + 6 * k, cy - 6 * k, 6 * k, 2 * k, 0);
  final c = k * 1.3, y = cy - 25 * c;
  // La roca y la hierba, un pelo por encima de cero: así se sabe qué es gato.
  final tones = b.tones;
  for (var p = 0; p < tones.length; p++) {
    if (tones[p] == 0) tones[p] = _ground;
  }
  if (play == null && k < .6) {
    // La loma sube hasta sus patas: entre las dos no puede asomar el agua.
    return _paintTinyCat(b, s, cx, cy - 3 * k);
  }
  paintCat(b, s, seconds, cx, y, c, play);
  _rimLight(b, s, cx, y, c);
  if (play != null && play.visible) paintLure(b, s, seconds, play);
}

/// Casi cero: se ve igual de oscuro.
const _ground = 1e-4;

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
  final r = SceneRandom(2024), winter = b.land.season == Season.winter;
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
        // En invierno solo queda la hoja.
        if (!winter) {
          b
            ..line(foot, base, x, y, 0, thick: k > .9 ? 1.4 : 1)
            ..bitmap(_tulip, x - 4.7 * k, y - 7 * k, 0, k: k * 1.35);
        }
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
        // En invierno, el rastrojo: tallos cortos y sin espiga.
        final x = at * w, base = top(x) + 2;
        final length = tall * k * (winter ? .3 : 1);
        final bend = winter ? 0.0 : push(at, tall) + (at < .5 ? 4 : -4) * k;
        for (var j = 0.0; j < length; j++) {
          final t = j / length;
          b.put(x + bend * t * t, base - j, 0);
        }
        if (winter) continue;
        // Los granos, en espiga, y las barbas solo en la punta.
        final px = x + bend, y = base - length;
        for (var g = 0; g < 6; g++) {
          final gy = y + g * 2.4 * k, gx = px - bend * g * .06;
          final wide = const [1.2, 2.0, 2.6, 2.6, 2.2, 1.4][g] * k;
          b.rect(gx - wide, gy, wide * 2, math.max(1, 1.5 * k), 0);
        }
        b.line(px, y, px + bend * .3, y - 6 * k, 0);
      }
      if (winter) return;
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
  // A distinta altura: a la par parecían dos ojos.
  for (final (dx, dy) in const [(-9, 2), (4, 7)]) {
    final gx = x + (dx - 4) * k + push * .5, gy = wire + dy * k;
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
/// No se mueve y solo la noche la aclara u oscurece: se calcula una vez para cada búfer.
class _Bank {
  _Bank(ToneBuffer b, Noise noise, double Function(num) top)
    : _dims = Float64List(b.tones.length),
      _tips = Uint8List(b.tones.length) {
    final w = b.width, h = b.height, k = b.unit;
    final roof = const {
      LandKind.city,
      LandKind.desert,
      LandKind.ice,
    }.contains(b.land.kind);
    _from = b.tones.length;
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
      final first = math.max(0, (y0 - shade - 12 * k).floor());
      for (var y = 0; y < h; y++) {
        final p = y * w + x;
        if (y < first) {
          _dims[p] = 1;
          continue;
        }
        _from = math.min(_from, y * w);
        if (y >= front) {
          _dims[p] = 0;
        } else if (y >= behind) {
          // Más clara en la punta y perdiéndose hacia abajo.
          final t = (y - behind) / math.max(1, front - behind);
          _dims[p] = 1 - t * .7;
          _tips[p] = 1;
        } else {
          final near = 1 - ((behind - y) / shade).clamp(0.0, 1.0);
          _dims[p] = 1 - near * near * (.35 + side * .35);
        }
      }
    }
    if (b.land.kind == LandKind.cove) _growBlades(b, top);
  }

  /// Cuánto queda del tono que hubiera o, en las puntas ([_tips]), de la luz de la hierba.
  final Float64List _dims;
  final Uint8List _tips;

  /// El primer punto que cambia.
  late int _from;

  /// Las briznas de la cala: finas, torcidas y algo vencidas.
  void _growBlades(ToneBuffer b, double Function(num) top) {
    final w = b.width, h = b.height, k = b.unit, breeze = -.6 * k;
    final r = SceneRandom(2024);
    final blades = (w / k * 1.7).round();
    for (var i = 0; i < blades; i++) {
      final x = r.next() * w, tall = r.next();
      final length = (3 + tall * tall * tall * 17) * k;
      final lean = r.range(-.35, .35) * length;
      final y = top(x) + 2;
      for (var j = 0.0; j < length; j++) {
        final t = j / length;
        final px = (x + lean * t * t + breeze * t * t * tall * 2).floor();
        final py = (y - j).floor();
        if (px < 0 || px >= w || py < 0 || py >= h) continue;
        final p = py * w + px;
        _dims[p] = 0;
        _tips[p] = 0;
        _from = math.min(_from, p);
      }
    }
  }

  void paint(ToneBuffer b, SceneState s) {
    final back = lerp(.27, .13, s.night);
    final tones = b.tones, dims = _dims, tips = _tips;
    for (var p = _from; p < tones.length; p++) {
      tones[p] = (tips[p] == 1 ? back : tones[p]) * dims[p];
    }
  }
}

final _banks = Expando<_Bank>();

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
  bool near = false,
}) {
  if (near) {
    if (breath) b.bitmap(_nearBack, cx, y - 1, 0);
    b
      ..bitmap(_nearAsleep, cx, y, 0)
      ..disc(cx + 10.5 * c, y + 10.5 * c, 11 * c, 3.5 * c, 0);
    return;
  }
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
            t[j * w + i + side] > _ground * 2 &&
            // Los ojos y la bufanda no son el fondo: detrás sigue el gato.
            t[j * w + (i + 4 * side).clamp(0, w - 1)] != 0)
          j * w + i,
  ];
  for (final p in lit) {
    b.set(p, .62 * power);
  }
}

/// El gato, con la esquina en [cx], [top] y a escala [c], y quien venga a verlo.
void paintCat(
  ToneBuffer b,
  SceneState s,
  double seconds,
  double cx,
  double top,
  double c,
  CatPlay? play,
) {
  _paintCat(b, s, seconds, cx, top, c, play);
  if (play != null) _paintVisit(b, s, seconds, cx, top, c, play);
}

/// Si puede venir la mariposa o, de noche, la luciérnaga.
bool _calling(SceneState s) =>
    s.fair > .5 && (s.night < .3 || s.night > .7) && s.mask < .5 && s.smog < .5;

/// En cada ronda de 30 segundos: cuándo levanta la zarpa hacia la mariposa ya posada, lo
/// que dura el gesto y cuándo ha salido ella de la imagen.
const _shoo = 10.6, _swipe = .8, _gone = 14.6;

/// Llega dando tumbos y se posa en la cabeza; Cala levanta la zarpa y se va por el otro
/// lado. Si se mueve antes, echa a volar desde donde esté.
void _paintVisit(
  ToneBuffer b,
  SceneState s,
  double seconds,
  double cx,
  double top,
  double c,
  CatPlay play,
) {
  if (play.still || !_calling(s)) return;
  final visit = seconds % 30;
  if (visit <= 3 || visit >= _gone) return;
  final fled = play.flee(seconds, visit);
  double away(double at) => at <= 8
      ? 1 - smoothstep(3, 8, at)
      : smoothstep(_shoo + _swipe * .4, _gone, at);
  var far = away(visit), side = visit <= 8 ? -1 : 1, still = far == 0;
  if (fled) {
    final from = play.fledAt % 30, t = seconds - play.fledAt;
    // Asustada, sale más deprisa que cuando se va sola.
    if (t > 2.6) return;
    far = lerp(away(from), 1, smoothstep(0, 2.6, t));
    side = from <= 8 ? -1 : 1;
    still = false;
  }
  // La luciérnaga, en medio de la cabeza; la mariposa, en la punta de la oreja derecha,
  // que entre las dos se confunde con ellas.
  final day = s.night < .5;
  final (seat, rise) = day
      ? _earTip(s, cx, top, c, near: play.near)
      : (cx + 6 * c, top);
  final bx = seat + far * (side * 34 + math.sin(seconds * 5) * 4) * c;
  // Entra y sale por arriba, fuera de la imagen.
  final high = 22 + math.sin(seconds * 7) * 4 + 150 * far * far;
  // Con gorro se posa en lo alto.
  final perch = day ? 0.0 : (_santa(s) ? 5.0 : .4) * c;
  final by = rise - perch - far * high * c;
  _visitor(b, s, seconds, bx, by, flaps: still ? 1.5 : 7, small: c < .8);
}

/// El centro de la mariposa posada en la oreja o, con el gorro de Navidad, que la tapa, en
/// el pompón.
(double, double) _earTip(
  SceneState s,
  double cx,
  double top,
  double c, {
  required bool near,
}) {
  if (_santa(s)) {
    return ((cx + 10.5 * c).floorToDouble(), (top - 2 * c).floorToDouble() - 4);
  }
  final column = near ? 16 : (10 * c).ceil();
  return ((cx + column).floorToDouble(), top.floorToDouble() - 3);
}

void _paintCat(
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
  final light = (play?.near ?? false) ? 1.0 : lerp(.8, 1, s.night);
  final wet = s.rain > .4;
  final shelter = play == null
      ? 0.0
      : smoothstep(.3, .7, s.rain) * (1 - smoothstep(.1, .6, s.storm));
  final turn =
      play?.umbrellaTurn(seconds, open: shelter, gusty: s.gust > .1) ?? 0;
  final petted = play?.petted ?? false;
  final free = play != null && !petted && !play.visible;
  final asleep =
      play != null && play.asleep(night: s.night > .5, wet: wet || s.snow > .4);
  final flop = !asleep && free && s.heat > .5 && !wet;
  final down = asleep || flop, lie = play?.lie(down: down) ?? 0;
  if (lie > 0 && (lie < 1 || !down)) {
    _paintSettling(b, s, cx, top, c, smoothstep(0, 1, lie), shelter);
    return;
  }
  if (asleep && lie == 1) {
    final y = top + _lying * c;
    _paintLying(b, cx, y, c, breath: seconds % 3.4 > 1.7, near: play.near);
    if (play.near) {
      b
        ..rect(cx + 2, y + 9, 3, 1, light)
        ..rect(cx + 8, y + 9, 3, 1, light);
    } else {
      b
        ..rect(cx + c, y + 6 * c, 2 * c, 1, light)
        ..rect(cx + 5 * c, y + 6 * c, 2 * c, 1, light);
    }
    // También duerme con el gorro y la bufanda.
    if (_wrapped(s)) {
      _wool(b, cx + 8 * c, y + 4 * c, 2.6 * c, 5.4 * c, true);
    } else if (play.collar) {
      _paintBell(b, cx + 10, y + 14);
    }
    _paintHat(b, s, cx - 2.5 * c, y + 1.6 * c, c, shelter);
    for (var i = 0; i < 2; i++) {
      final t = (seconds / 3.4 + i / 2) % 1;
      if (t > .85) continue;
      // Con el gorro, al lado: encima se confundía con él.
      final zx = (cx + (1 - t * 5 - (_santa(s) ? 8 : 0)) * c).round();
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
  final y = top - (play?.lift ?? 0) * c;
  if (flop && lie == 1) {
    _paintFlop(
      b,
      seconds,
      cx,
      top,
      c,
      light,
      still: play.still,
      near: play.near,
    );
    return;
  }
  // En la tormenta el susto va con el rayo, que cae cada siete segundos.
  final scared = free && s.storm > .5;
  final bolt = play?.still ?? false ? 3.0 : seconds % 7;
  if (scared && bolt < _hop.$2 || scared && bolt >= _hop.$2 && bolt < _out) {
    _paintScared(b, s, bolt, cx, top, c, near: play.near);
    return;
  }
  // El paraguas, que la racha vuelve del revés.
  final flip = 1 - 2 * (smoothstep(9, 9.3, turn) - smoothstep(12, 12.4, turn));
  if (shelter > .02) _paintUmbrella(b, s, seconds, cx, y, c, shelter, flip);
  final soaked = wet && (shelter < .5 || flip < 0 || petted || turn > 12);
  if (play != null &&
      !play.visible &&
      !play.busy &&
      s.snow > .4 &&
      s.freeze > .2) {
    _paintSnowman(b, s, cx - 7 * c, top + 22 * c, c, near: play.near);
  }
  // La mariposa, o la luciérnaga, que se le posa en la cabeza.
  final visit = free && !play.still && _calling(s) ? seconds % 30 : 0.0;
  // Si Cala se mueve, se asusta y se va.
  final fled = play?.flee(seconds, seconds % 30) ?? false;
  final landed = !fled && visit > 8 && visit < _shoo + _swipe;
  // Cada pocos segundos gira la cabeza o sacude una oreja.
  final look =
      play?.look ??
      switch (landed ? 0 : seconds % 13) {
        > 6 && < 8.5 => -1,
        > 10 && < 11.2 => 1,
        _ => 0,
      };
  final twitch = (play?.flick ?? false) || !landed && seconds % 5.3 > 5.05;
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
          !(visit > 3 && visit < _gone)
      ? seconds % 8
      : 8.0;
  final (toss, dip) = _sneezePose(sneeze);
  final back = toss + (play?.lean ?? 0), nod = dip + (play?.nod ?? 0);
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
  final near = play?.near ?? false;
  // Con la cabeza en el cuenco, la bufanda queda por detrás: por delante le tapaba los ojos.
  final bowed = near && nod >= 2;
  if (near) {
    b.bitmap(
      _nearBody,
      (cx - jolt - shiver * .6).roundToDouble(),
      y + (9 * c).round(),
      0,
    );
    if (bowed && _wrapped(s)) _paintScarf(b, s, seconds, cx, y, c);
    b.bitmap(
      identical(head, _catWet)
          ? _nearWet
          : identical(head, _catTwitch)
          ? _nearTwitch
          : _nearHead,
      hx,
      hy,
      0,
    );
  } else {
    b
      ..bitmap(
        _cat.sublist(9),
        cx - jolt - shiver * .6,
        y + (9 * c).round(),
        0,
        k: c,
      )
      ..bitmap(head, hx, hy, 0, k: c);
  }
  // El cuello, si la cabeza se separa del cuerpo.
  if (nod < 0) b.rect(cx + 3 * c, y + 7 * c, 7 * c, 3 * c, 0);
  // El collar; con la cabeza en el cuenco no se le ve.
  if ((play?.collar ?? false) && nod < 2 && !_wrapped(s)) {
    _paintCollar(b, cx + 5, y + 16);
  }
  // La cola se mece, con la punta más suelta y con retraso. Con mimos, más.
  final sway = play?.sway;
  final swing = sway != null
      ? sway * math.pi * 2
      : seconds * 1.3 + math.sin(seconds * .4);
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
  if (petted) {
    final t = play!.petting;
    for (final eye in near ? const [5, 11] : const [3, 7]) {
      b.bitmap(_happy, hx + eye * (near ? 1 : c), hy + eyes * c, light);
    }
    _sticker(
      b,
      _heart,
      // Con paraguas o gorro, a un lado.
      cx +
          (4 +
                  math.sin(t * 7) -
                  (shelter > .02
                      ? 16
                      : _hatOf(s) != null || _santa(s)
                      ? 12
                      : 0)) *
              c,
      y - (6 + t * play.climb) * c,
      1,
      shade: .75,
    );
  } else if (sneeze > .35 && sneeze < _sneezeTime) {
    // Con los ojos apretados.
    for (final eye in const [3, 7]) {
      b.bitmap(_happy, hx + eye * c, hy + (eyes - .5) * c, light);
    }
  } else if (near) {
    // Los mismos ojos que en la app, pero también de día: es una mascota.
    final shut = play!.blink;
    for (final eye in const [5, 12]) {
      final low = hy + (eyes * c).round();
      b.rect(hx + eye, low + (shut ? 1 : 0), 2, shut ? 1 : 2, light);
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
  // Con mascarilla no sale nada.
  if (sneeze > _sneezeAt && s.mask <= .5) {
    _paintSneeze(b, sneeze - _sneezeAt, hx, hy, c);
  }
  // La zarpa sube a por quien se le ha posado encima.
  final shoo = landed && visit > _shoo
      ? math.sin((visit - _shoo) / _swipe * math.pi)
      : 0.0;
  final reach = math.max(play?.reach ?? 0, shoo);
  final (aimX, aimY) = shoo > 0
      ? (s.night < .5 ? .55 : -.55, -.84)
      : (play?.aimX ?? 0, play?.aimY ?? 0);
  if (reach > 0) {
    // La pata, del hombro a la lucecita, sin hueco con el cuello.
    if (aimX < 0) b.rect(cx + 2 * c, y + 8.5 * c, 3 * c, 3 * c, 0);
    for (var j = 0.0; j <= 1; j += .08) {
      final d = j * reach * 12 * c, r = (j > .85 ? 1.9 : 1.4) * c;
      b.disc(
        cx + (aimX < 0 ? 4 : 8) * c + aimX * d,
        y + 12 * c + aimY * d,
        r,
        r,
        0,
      );
    }
  }
  // Por encima de la pata: si no, al levantarla le borraba un trozo.
  if (play != null && _wrapped(s) && !bowed) {
    _paintScarf(b, s, seconds, cx, y, c);
  }
}

/// Bufanda, con la punta al viento. Más estrecha que el cuello y con rayas casi tan oscuras
/// como el gato: si no, parece un hueco por el que se ve el fondo.
void _paintScarf(
  ToneBuffer b,
  SceneState s,
  double seconds,
  double cx,
  double y,
  double c,
) {
  final flap = math.sin(seconds * 3) * (.5 + windForce(s.wind) * 1.5);
  // El sitio se cuenta desde el gato, que puede estar a media fila.
  _wool(
    b,
    cx + (7.6 + flap * .6) * c,
    (y + 11 * c).roundToDouble(),
    2.6 * c,
    5 * c,
    true,
  );
  _wool(b, cx + 2.6 * c, (y + 8.7 * c).roundToDouble(), 7.8 * c, 2.6 * c);
}

/// El collar: una cinta que se curva sobre el pecho, rodeada de gato por todas partes para
/// que no parezca un hueco del cuello, y una medalla redonda colgando.
void _paintCollar(ToneBuffer b, double x, double y) {
  b
    ..rect(x, y, 1, 1, .75)
    ..rect(x + 1, y + 1, 7, 1, .75)
    ..rect(x + 8, y, 1, 1, .5);
  _paintBell(b, x + 3, y + 2);
}

/// Medalla de cuatro por cuatro: clara, con la sombra abajo a la derecha.
void _paintBell(ToneBuffer b, double x, double y) {
  b
    ..rect(x + 1, y, 2, 4, 1)
    ..rect(x, y + 1, 4, 2, 1)
    ..rect(x + 3, y + 2, 1, 1, .5)
    ..rect(x + 2, y + 3, 1, 1, .5);
}

/// Si hace para llevar bufanda.
bool _wrapped(SceneState s) => s.chill > .7 || s.snow > .4;

/// Un trozo de bufanda, a rayas y con borde. [down] si cuelga.
void _wool(
  ToneBuffer b,
  double x,
  double y,
  double w,
  double h, [
  bool down = false,
]) {
  final x0 = x.round(), y0 = y.round();
  final wide = math.max(2, w.round()), tall = math.max(2, h.round());
  final edge = down ? 1 : math.max(1, (w * .16).round());
  b.rect(x0 - edge, y0 - 1, wide + edge * 2, tall + 2, 0);
  if (down) b.rect(x0, y0, wide, tall + 1, 0);
  for (var j = 0; j < tall; j++) {
    for (var i = 0; i < wide; i++) {
      final stripe = (down ? j : i + j) ~/ 2 % 2 == 0;
      // Es redonda: se va a la sombra hacia abajo y a la derecha, en trama.
      final t = down
          ? (i + .5) / wide * .6 + (j + .5) / tall * .4
          : (i + .5) / wide * .5 + (j + .5) / tall * .5;
      b.put(x0 + i, y0 + j, stripe ? 1 - .3 * smoothstep(.25, 1, t) : .3);
    }
  }
}

bool _santa(SceneState s) => s.dress >= .5 && s.has(Decor.santaHat);

/// El gorro del día y lo que sube sobre la cabeza.
(List<String>, double)? _hatOf(SceneState s) => switch (s) {
  _ when s.dress < .5 => null,
  _ when s.has(Decor.partyHat) => (_partyHat, 4.0),
  _ when s.has(Decor.crown) => (_crown, 1.0),
  _ => null,
};

/// Gorro de Navidad, de fiesta o corona, entre las orejas. Bajo el paraguas no cabe.
void _paintHat(
  ToneBuffer b,
  SceneState s,
  double hx,
  double hy,
  double c,
  double shelter,
) {
  if (shelter > .02) return;
  if (_santa(s)) return _paintSantaHat(b, s, hx, hy, c);
  final hat = _hatOf(s);
  if (hat == null) return;
  final (rows, up) = hat;
  final light = lerp(1, .85, s.night);
  final w = rows.first.length * c, h = rows.length * c;
  final width = w.round(), height = h.round();
  // La cabeza ocupa de la columna 2 a la 10: el centro es la 6.
  final x0 = (hx + 6.5 * c - w / 2).round(), y0 = (hy - up * c).round();
  final sun = landLook(b, s, orbGlow(b, s)).light;
  int cell(int i, int j) {
    if (i < 0 || j < 0 || i >= width || j >= height) return 46;
    final row = rows[math.min(rows.length - 1, j ~/ c)];
    return row.codeUnitAt(math.min(row.length - 1, i ~/ c));
  }

  for (var j = -1; j <= height; j++) {
    for (var i = -1; i <= width; i++) {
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
        final u = width <= 1 ? 0.0 : i / (width - 1) * 2 - 1,
            v = height <= 1 ? 0.0 : j / (height - 1);
        final shade = relight(sun, hx, hy, u * .45, .2 - v * .45, b.span);
        final tone = code == 35
            ? math.max(.82, .96 + shade)
            : lerp(.3, .52, s.night) + shade;
        b.put(x0 + i, y0 + j, tone.clamp(.06, 1.0) * light);
      }
    }
  }
}

/// Gorro de Navidad, en las columnas de la cabeza: ribete y pompón claros y tela a media
/// luz, vencida hacia un lado. Pequeño y sencillo, a petición del usuario (26-12-2026).
const _santaHat = [
  '....oooo.....',
  '...ooooooo##.',
  '...ooooooo##.',
  '...oooooo....',
  '...ooooooo...',
  '..#########..',
  '..#########..',
];

/// El gorro de Navidad, calado hasta la frente. Celda a celda con la cabeza, para que encaje
/// a cualquier tamaño.
void _paintSantaHat(
  ToneBuffer b,
  SceneState s,
  double hx,
  double hy,
  double c,
) {
  final light = lerp(1, .85, s.night);
  final width = (_santaHat.first.length * c).round();
  final height = (_santaHat.length * c).round(), y0 = (hy - 3 * c).round();
  // La cabeza, ampliada, cae en celdas enteras: el ribete le deja una a cada lado.
  final left = c.ceil() + 1, right = (12 * c).ceil() - 2;
  int cell(int i, int j) {
    if (i < 0 || j < 0 || i >= width || j >= height) return 46;
    final row = math.min(_santaHat.length - 1, j ~/ c);
    if (row > 4) return i >= left && i <= right ? 35 : 46;
    return _santaHat[row].codeUnitAt(
      math.min(_santaHat.first.length - 1, i ~/ c),
    );
  }

  for (var j = -1; j <= height; j++) {
    for (var i = -1; i <= width; i++) {
      final code = cell(i, j);
      if (code != 46) {
        // La tela, clara a un lado y oscura al otro, en trama.
        final cloth = lerp(.66, .34, i / c / 9) * light;
        b.put(hx + i, y0 + j, code == 35 ? 1 : cloth);
      } else if (cell(i - 1, j) != 46 ||
          cell(i + 1, j) != 46 ||
          cell(i, j - 1) != 46 ||
          cell(i, j + 1) != 46) {
        b.put(hx + i, y0 + j, 0);
      }
    }
  }
}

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
  double c, {
  bool near = false,
}) {
  final up = age < _hop.$1 ? math.sin(age / _hop.$1 * math.pi) * 5 : 0.0;
  // Baja deprisa y sube despacio. La roca es de su color: basta con hundirlo.
  final down =
      14 *
      smoothstep(_hop.$2, _hop.$2 + .3, age) *
      (1 - smoothstep(_out - .8, _out, age));
  final y = top + ((down - up) * c).round();
  // Al saltar se estira: las patas de atrás no dejan la roca.
  if (up > 0) b.bitmap(_cat.sublist(9), cx, top + (9 * c).round(), 0, k: c);
  near ? b.bitmap(_nearHead, cx, y, 0) : b.bitmap(_catHead, cx, y, 0, k: c);
  if (down < 13 && near) {
    b.bitmap(
      _nearBody.sublist(0, math.max(1, 20 - (down * c).floor())),
      cx,
      y + (9 * c).round(),
      0,
    );
  } else if (down < 13) {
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
  if (near) {
    b
      ..rect(cx + 5, y + 8, 2, 2, eye)
      ..rect(cx + 12, y + 8, 2, 2, eye);
    return;
  }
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

/// De sentado a tumbado, con [t] de 0 a 1: se agacha a la vez que se estira. Las dos
/// siluetas, del mismo color, se funden en una.
void _paintSettling(
  ToneBuffer b,
  SceneState s,
  double cx,
  double top,
  double c,
  double t,
  double shelter,
) {
  final down = _lying * t, y = top + (down * c).round();
  b.bitmap(_catHead, cx, y, 0, k: c);
  b.bitmap(
    _cat.sublist(9, math.max(10, 22 - down.floor())),
    cx,
    y + (9 * c).round(),
    0,
    k: c,
  );
  // La cola se recoge hacia el suelo.
  for (var j = 0.0; j < 1; j += .05) {
    b.rect(
      cx + (13 + math.sin(j * 2.4) * 9) * c,
      top + (20 - j * 14 * (1 - t)) * c,
      math.max(1, 2.4 * c),
      math.max(1, 2 * c),
      0,
    );
  }
  _paintLying(b, cx, top + (_lying + (1 - t) * 8) * c, c, breath: false);
  if (_wrapped(s)) {
    t < .6
        ? _wool(b, cx + 1.8 * c, y + 8.4 * c, 9.4 * c, 2.8 * c)
        : _wool(b, cx + 8 * c, top + (_lying + 4) * c, 2.6 * c, 5.4 * c, true);
  }
  _paintHat(b, s, cx - 2.5 * c * t, y + 1.6 * c * t, c, shelter);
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
  bool near = false,
}) {
  final y = top + _lying * c;
  _paintLying(b, cx, y, c, breath: seconds % 2.2 > 1.1, near: near);
  if (near) {
    b
      ..rect(cx + 2, y + 9, 3, 1, light)
      ..rect(cx + 8, y + 9, 3, 1, light);
  } else {
    b
      ..rect(cx + c, y + 6 * c, 2 * c, 1, light)
      ..rect(cx + 5 * c, y + 6 * c, 2 * c, 1, light);
  }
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
              ? light * (1 - .12 * d / size)
              : light * (.6 - .16 * d / size),
        );
      }
    }
  }
}

/// Muñeco de nieve: dos bolas y dos ojos. Crece con las horas y se deshace hacia la
/// medianoche.
void _paintSnowman(
  ToneBuffer b,
  SceneState s,
  double x,
  double y,
  double c, {
  bool near = false,
}) {
  final grow =
      smoothstep(-6, 19, s.hour) *
      (1 - smoothstep(22, 23.8, s.hour)) *
      smoothstep(.4, .9, s.snow);
  if (grow < .15) return;
  // Más pequeño no se reconoce: asoma de la roca o se hunde en ella.
  final size = math.max(.66, grow);
  final r = 4.6 * c * size, h = 3.2 * c * size;
  final sunk = (1 - math.min(1, grow / size)) * (r * 1.7 + h * 1.7);
  final face = y + sunk - r * 1.7 - h * .7, belly = y + sunk - r * .8;
  final glow = orbGlow(b, s);
  final side = glow == null ? 0.0 : sideLight(b, glow.x, 1, x);
  final under = near ? Float32List.fromList(b.tones) : null;
  b
    ..disc(x, belly, r + 1, r + 1, 0)
    ..disc(x, face, h + 1, h + 1, 0);
  _snowball(b, s, x, belly, r, side);
  _snowball(b, s, x, face, h, side);
  // Que se asiente en la roca.
  final foot = y + r * .1;
  if (under == null) {
    b.rect(x - r - 2, foot, r * 2 + 4, r + 2 + sunk, 0);
  } else {
    // De cerca la roca tiene dibujo: vuelve a su sitio por delante de la bola.
    final from = foot.round() * b.width;
    b.tones.setRange(from, b.tones.length, under, from);
  }
  if (face > y - h * .2) return;
  final eye = math.max(1, (c * size).round());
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

/// Lo que persigue: una mariposa o, de noche, una luciérnaga.
void paintLure(ToneBuffer b, SceneState s, double seconds, CatPlay play) =>
    _visitor(b, s, seconds, play.x, play.y, flaps: 7, small: play.scale < .8);

/// La mariposa o, de noche, la luciérnaga, con el centro en [x], [y]. La mariposa va en las
/// celdas de la escena; la luciérnaga, la gota y el copo, en puntos finos.
void _visitor(
  ToneBuffer b,
  SceneState s,
  double seconds,
  double x,
  double y, {
  required double flaps,
  required bool small,
}) {
  // Con mal tiempo no hay bichos: una gota gorda o un copo.
  if (s.snow > .4 || s.rain > .4) {
    _fine(b, s.snow > .4 ? _flake : _drop, x, y);
    return;
  }
  if (s.night < .5) {
    _paintButterfly(
      b,
      (small ? _tinyButterfly : _butterfly)[(seconds * flaps).floor() % 2],
      x,
      y,
    );
    return;
  }
  // La luz late despacio, sin apagarse del todo.
  final beat = .5 + .5 * math.sin(seconds * 2.6), power = .5 + .25 * beat;
  for (var j = -9; j <= 9; j++) {
    for (var i = -9; i <= 9; i++) {
      final d = math.sqrt(i * i + j * j) / 9.5;
      if (d < 1) b.add(x + i, y + j, (1 - d) * (1 - d) * power);
    }
  }
  // Una bola: el centro encendido, algo hacia arriba, y el borde deshecho en trama.
  final px = (x * 2).round() / 2, py = (y * 2).round() / 2;
  final size = 4.6 + beat;
  for (var j = -6; j <= 6; j++) {
    for (var i = -6; i <= 6; i++) {
      if (i * i + j * j > size * size) continue;
      final d = math.sqrt((i + .8) * (i + .8) + (j + 1) * (j + 1)) / size;
      final v = 4.7 - d * d * 3.1, low = v.floor();
      final ink = math.min(4, v - low > bayerAt(i, j) ? low + 1 : low);
      if (ink > 1) {
        b.details.add((x: px, y: py, dx: i, dy: j, ink: ink));
      }
    }
  }
}

/// Un ala a la luz, otra en sombra y el borde oscuro, en tonos puros: sin trama.
void _paintButterfly(ToneBuffer b, List<String> rows, double x, double y) {
  final x0 = x.round() - rows.first.length ~/ 2,
      y0 = y.round() + 3 - rows.length;
  for (final border in const [true, false]) {
    for (final (j, row) in rows.indexed) {
      for (var i = 0; i < row.length; i++) {
        final c = row[i], px = x0 + i, py = y0 + j;
        if (c == '.') continue;
        if (!border) {
          b.put(px, py, switch (c) {
            '#' => 1,
            'o' => .75,
            _ => 0,
          });
        } else if (c != 'x') {
          b
            ..put(px - 1, py, 0)
            ..put(px + 1, py, 0)
            ..put(px, py - 1, 0)
            ..put(px, py + 1, 0);
        }
      }
    }
  }
}

/// Dibujo en puntos finos, dos por celda, rodeado de oscuro.
void _fine(ToneBuffer b, List<String> rows, double x, double y) {
  final left = rows.first.length ~/ 2, up = rows.length ~/ 2;
  // De media en media celda, para que se mueva con más suavidad.
  final px = (x * 2).round() / 2, py = (y * 2).round() / 2;
  void dot(int i, int j, int ink) =>
      b.details.add((x: px, y: py, dx: i - left, dy: j - up, ink: ink));
  for (final border in const [true, false]) {
    for (final (j, row) in rows.indexed) {
      for (var i = 0; i < row.length; i++) {
        final c = row[i];
        if (c == '.') continue;
        if (!border) {
          dot(i, j, switch (c) {
            '#' => 4,
            '+' => 3,
            'o' => 2,
            _ => 0,
          });
        } else if (c != 'x') {
          dot(i - 1, j, 0);
          dot(i + 1, j, 0);
          dot(i, j - 1, 0);
          dot(i, j + 1, 0);
        }
      }
    }
  }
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

///
/// Con [shade], ese tono en la mitad de abajo y a la derecha, para darle volumen.
void _sticker(
  ToneBuffer b,
  List<String> rows,
  num x,
  num y,
  double tone, {
  double? shade,
}) {
  final px = x.round(), py = y.round();
  for (final (i, j) in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
    b.bitmap(rows, px + i, py + j, 0);
  }
  b.bitmap(rows, px, py, tone);
  if (shade == null) return;
  for (final (j, row) in rows.indexed) {
    for (var i = 0; i < row.length; i++) {
      if (row[i] == '#' && i + j > row.length - 1) b.put(px + i, py + j, shade);
    }
  }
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

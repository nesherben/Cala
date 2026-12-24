import 'dart:math' as math;

import '../cat_play.dart';
import '../noise.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';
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

/// Con las orejas gachas, por la lluvia.
final _catWet = [
  '....................',
  '....................',
  '...#######..........',
  '.###########........',
  ..._cat.sublist(4, 9),
];

/// Hecho un ovillo.
const _catAsleep = [
  '...........#####....',
  '.........#########..',
  '.#...#..###########.',
  '.##.##.############.',
  '.#######.##########.',
  '########.###########',
  '####################',
  '####################',
  '####################',
  '.###################',
];

const _fan = ['.#####.', '#######', '#######', '.#####.', '...#...'];

/// Ojo cerrado de gusto, corazón, zeta y mariposa. Siempre a su tamaño.
const _happy = ['.#.', '#.#'];
const _heart = ['.#.#.', '#####', '#####', '.###.', '..#..'];
const _zed = ['#####', '...#.', '..#..', '.#...', '#####'];
const _wings = [
  ['##.##', '##.##', '.#.#.'],
  ['.#.#.', '.#.#.', '.#.#.'],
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
  final w = b.width, h = b.height, k = b.unit;
  final breeze = -.6 * k;
  double top(num x) =>
      h -
      (9 + noise.soft(x * .9 / k, 100) * 12) * k -
      // El suelo sube hacia los lados y deja ver el mar en el centro.
      math.pow((x / w - .5).abs() * 2, 3) * 13 * k;
  for (var x = 0; x < w; x++) {
    final y0 = top(x).floor();
    for (var y = math.max(0, y0); y < h; y++) {
      b.tones[y * w + x] = 0;
    }
  }
  // Briznas: finas, torcidas y algo vencidas.
  final r = SceneRandom(2024);
  final blades = (w / k * .95).round();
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
      // Hacia donde cae la lluvia: a la izquierda.
      final push = (sway * 5.5 - 8) * force * k * tall / 45;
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

  // La roca del gato.
  final cx = w * (b.round ? .7 : .64);
  final cy = top(cx + 8 * k) - (b.round ? 15 : 5) * k;
  b
    ..disc(cx + 9 * k, cy + 9 * k, 30 * k, 13 * k, 0)
    // Que no asome el mar entre el gato y la roca.
    ..rect(cx + 2 * k, cy - 5 * k, 20 * k, 4 * k, 0);
  final c = k * 1.3, y = cy - 25 * c;
  paintCat(b, s, seconds, cx, y, c, play);
  if (play != null && play.visible) paintLure(b, s, seconds, play);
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
  if (play != null &&
      play.asleep(night: s.night > .5, wet: wet || s.snow > .4)) {
    final y = top + 11 * c;
    // Respira: el lomo sube una celda.
    if (seconds % 3.4 > 1.7) b.bitmap(_catAsleep, cx, y - 1, 0, k: c);
    b
      ..bitmap(_catAsleep, cx, y, 0, k: c)
      ..rect(cx + c, y + 6 * c, 2 * c, 1, light)
      ..rect(cx + 5 * c, y + 6 * c, 2 * c, 1, light);
    for (var i = 0; i < 2; i++) {
      final t = (seconds / 3.4 + i / 2) % 1;
      if (t > .85) continue;
      _sticker(b, _zed, cx + (1 - t * 5) * c, y - (4 + t * 15) * c, 1);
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
  final shelter = play == null
      ? 0.0
      : smoothstep(.3, .7, s.rain) * (1 - smoothstep(.1, .6, s.storm));
  final turn = shelter > 0 && s.gust > .1 && !play!.still ? seconds % 16 : 0.0;
  final flip = 1 - 2 * (smoothstep(9, 9.3, turn) - smoothstep(12, 12.4, turn));
  if (shelter > .02) _paintUmbrella(b, s, cx, y, c, shelter, flip);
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
  if (identical(head, _catWet)) {
    // Las puntas asoman a los lados.
    b
      ..rect(hx, y + 3 * c, c + 1, 2 * c, 0)
      ..rect(hx - 1.5 * c, y + 4 * c, 1.5 * c + 1, 2 * c, 0)
      ..rect(hx + 12 * c - 1, y + 3 * c, c + 1, 2 * c, 0)
      ..rect(hx + 13 * c - 1, y + 4 * c, 1.5 * c + 1, 2 * c, 0);
  }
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
    // Bufanda, con la punta al viento.
    final flap = math.sin(seconds * 3) * (.5 + windForce(s.wind) * 1.5);
    b
      ..rect(cx + 2 * c, y + 9 * c, 9 * c, 2 * c, .75)
      ..rect(cx + 8 * c, y + 11 * c, 2 * c, 2 * c, .75)
      ..rect(cx + (8 + flap) * c, y + 13 * c, 2 * c, 2 * c, .75);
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
    final by = hy + .6 * c - away * (22 + math.sin(seconds * 7) * 4) * c;
    final beat = seconds * (landed ? 1.5 : 7);
    _sticker(b, _wings[beat.floor() % 2], bx - 2, by - 1, 1);
    b.rect(bx, by - 1, 1, 3, 0);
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
    // La cola, tiesa.
    b
      ..rect(cx + 10 * c, y + 19 * c, 7 * c, 2 * c, 0)
      ..rect(cx + 15 * c, y + 8 * c, 2 * c, 12 * c, 0);
  }
  if (age % 1.9 < .12) return;
  final eye = lerp(.95, 1, s.night);
  b
    ..rect(cx + 3.4 * c, y + 5 * c, 1.6 * c, 1.6 * c, eye)
    ..rect(cx + 7.8 * c, y + 5 * c, 1.6 * c, 1.6 * c, eye);
}

/// Paraguas liso. [open] de 0 a 1; [flip] es 1 del derecho y -1 del revés.
void _paintUmbrella(
  ToneBuffer b,
  SceneState s,
  double cx,
  double y,
  double c,
  double open,
  double flip,
) {
  final x = (cx + 6.5 * c).round(), up = (flip + 1) / 2;
  final base = y - 1.5 * c, half = 11 * c * open;
  // Del revés, el centro baja y el borde queda por encima, como una copa.
  final apex = base - lerp(2 * c, 7.5 * c * open, up);
  final rim = base - lerp(8 * c, 0, up);
  // El palo, por detrás del gato.
  b.rect(x - .4 * c, apex, math.max(1, .9 * c), 11 * c, 0);
  final tone = lerp(.95, .72, s.night), edge = half.ceil();
  for (var dx = -edge; dx <= edge; dx++) {
    final t = half < 1 ? 1.0 : dx / half;
    if (t.abs() > 1) continue;
    final cloth = rim + (apex - rim) * math.sqrt(1 - t * t);
    final from = math.min(cloth, rim), to = math.max(cloth, rim);
    b
      ..rect(x + dx, from - 1, 1, to - from + 2, 0)
      ..rect(x + dx, from, 1, math.max(1, to - from), tone);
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
  final y = top + 11 * c;
  // Respira: el lomo sube una celda.
  if (seconds % 2.2 > 1.1) b.bitmap(_catAsleep, cx, y - 1, 0, k: c);
  b
    ..bitmap(_catAsleep, cx, y, 0, k: c)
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
  _sticker(b, _fan, cx + (16 + wave) * c - 3, y - 8 * c - 4, light);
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

/// De día, una mariposa; de noche, una luciérnaga.
void paintLure(ToneBuffer b, SceneState s, double seconds, CatPlay play) {
  if (s.night < .5) {
    final wings = _wings[(seconds * 7).floor() % 2];
    _sticker(b, wings, play.x - 2, play.y - 1, 1);
    b.rect(play.x, play.y - 1, 1, 3, 0);
    return;
  }
  for (var j = -4; j <= 4; j++) {
    for (var i = -4; i <= 4; i++) {
      final d = math.sqrt(i * i + j * j) / 5;
      if (d < 1) b.add(play.x + i, play.y + j, (1 - d) * .6);
    }
  }
  b.rect(play.x - 1, play.y - 1, 2, 2, 1);
}

/// Dibujo claro con borde oscuro, para que se vea sobre cualquier fondo.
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

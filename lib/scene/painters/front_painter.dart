import 'dart:math' as math;

import '../cat_play.dart';
import '../noise.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';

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
  final y = top - (play?.lift ?? 0) * c;
  // Cada pocos segundos gira la cabeza o sacude una oreja.
  final look =
      play?.look ??
      switch (seconds % 13) {
        > 6 && < 8.5 => -1,
        > 10 && < 11.2 => 1,
        _ => 0,
      };
  final twitch = seconds % 5.3 > 5.05, petted = play?.petted ?? false;
  final head = play != null && wet
      ? _catWet
      : twitch
      ? _catTwitch
      : _catHead;
  final shake = wet && play != null ? _shakeAge(seconds, play) : null;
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
          !play.visible
      ? seconds % 8
      : 8.0;
  final (back, nod) = _sneezePose(sneeze);
  final hx = cx + (look * c + jolt * 2.4 + back * c).round();
  final hy = y + (nod * c).round();
  // La mascarilla va justo debajo de los ojos.
  final eyes = play != null && s.mask > .5 ? 3.8 : 5;
  // Al saltar se estira: las patas de atrás no dejan la roca.
  if (y < top) b.bitmap(_cat.sublist(9), cx, top + (9 * c).round(), 0, k: c);
  b
    ..bitmap(_cat.sublist(9), cx - jolt, y + (9 * c).round(), 0, k: c)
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

/// Cuánto hace que el gato mojado empezó a sacudirse: al acariciarlo y, si no juega,
/// cada nueve segundos. `null` si no toca.
double? _shakeAge(double seconds, CatPlay play) {
  final age = play.petted
      ? play.petting * 1.8
      : play.still || play.visible
      ? _splashTime
      : seconds % 9;
  return age < _splashTime ? age : null;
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

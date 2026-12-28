import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/landscape.dart';
import 'cat_play.dart';
import 'detail.dart';
import 'dither.dart';
import 'noise.dart';
import 'painters/front_painter.dart';
import 'painters/sea_painter.dart';
import 'painters/sky_painter.dart';
import 'palettes.dart';
import 'scene_params.dart';
import 'scenery.dart';
import 'tone_buffer.dart';

/// Lo que hace Cala en su widget. El orden es el de las filas de la lámina y el de
/// `PetWidget.kt`: el reposo, los juegos, la siesta y lo que pide.
enum PetMood {
  rest,
  love,
  butterfly,
  yarn,
  fish,
  nap,
  wantsFish,
  wantsYarn,
  wantsLove,
  gift,
}

/// Lo que se le ha regalado, por orden: collar, cojín y caja.
enum PetGift { collar, cushion, box }

/// El gato de cerca, para el widget de la mascota: una fila por [PetMood] y, en cada una,
/// [petFrames] imágenes seguidas que empiezan y acaban en la misma postura.
///
/// Va al doble de tamaño, para que quepan los detalles finos.
const petWidth = _wide * 2, petHeight = _high * 2, petFrames = 12;
final petSheet = (petWidth * petFrames, petHeight * PetMood.values.length);
const _wide = 64, _high = 80;

/// Donde empieza el agua.
const _shore = 58;

const _left = 18.0, _ground = 66.0, _scale = 1.5, _top = _ground - 22 * _scale;

final _scenery = Scenery();

/// Si a esta hora puede pedir algo: ni dormido ni con tormenta.
bool petAsks(SceneState s) => s.storm < .5 && !_dozing(s);

/// Si en reposo está tranquilo y solo hace un gesto de vez en cuando. Lo que manda el tiempo
/// no para, y la lluvia o la nieve no pueden ir hacia atrás.
bool petCalm(SceneState s) =>
    s.storm < .5 &&
    s.rain < .05 &&
    s.snow < .05 &&
    s.heat <= .5 &&
    s.freeze <= .5 &&
    !_dozing(s);

/// Lo que viene al tocar el aire, para decirlo en voz alta; `null`, la mariposa.
String? petLure(SceneState s) => switch (s) {
  _ when s.snow > .4 => 'flake',
  _ when s.rain > .4 => 'drop',
  _ when s.night >= .5 => 'firefly',
  _ => null,
};

bool _wet(SceneState s) => s.rain > .4 || s.snow > .4;

/// De noche y a la hora de la siesta, si no se moja.
bool _dozing(SceneState s) =>
    !_wet(s) &&
    s.storm < .5 &&
    s.heat < .5 &&
    (s.night > .5 || s.hour >= 14 && s.hour < 16);

/// [gifts]: cuántos regalos de [PetGift] tiene ya. [moods]: las filas que se quieren.
Uint32List petStrip(
  SceneState state, {
  int gifts = 0,
  List<PetMood> moods = PetMood.values,
}) {
  final across = petSheet.$1, tall = petHeight * moods.length;
  final out = Uint32List(across * tall);
  final back = _backdrop(state), b = ToneBuffer(_wide, _high);
  settle(back);
  // El cero exacto es de la roca: así se sabe dónde empieza.
  for (var p = 0; p < back.tones.length; p++) {
    if (back.tones[p] == 0) back.tones[p] = 1e-4;
  }
  final pixels = Uint32List(_wide * _high);
  final palette = ScenePalette.forState(state), inks = paletteInks(palette);
  // El asiento no cambia en toda la hora: se dibuja una vez.
  final seat = ToneBuffer(_wide, _high)..tones.setAll(0, back.tones);
  _seat(seat, state);
  // En la tormenta se esconde tras la roca: sin cojín.
  if (gifts > PetGift.cushion.index && state.storm < .5) _cushion(seat, state);
  for (final (row, mood) in moods.indexed) {
    for (var i = 0; i < petFrames; i++) {
      final (seconds, cat, toy) = _pose(state, mood, i);
      cat.collar = gifts > PetGift.collar.index;
      b.tones.setAll(0, back.tones);
      b.details.clear();
      paintPrecipitation(b, state, _scenery.drops, seconds);
      for (var p = 0; p < b.tones.length; p++) {
        if (seat.tones[p] != back.tones[p]) b.tones[p] = seat.tones[p];
      }
      // En la caja duerme más alto, con la cabeza asomada.
      final boxed = cat.drowsy && gifts > PetGift.box.index;
      if (boxed) cat.collar = false;
      paintCat(b, state, seconds, _left, _top - (boxed ? 5 : 0), _scale, cat);
      if (toy != null) {
        toy(b);
      } else if (cat.visible) {
        paintLure(b, state, seconds, cat);
      }
      if (boxed) _box(b, state);
      dither(b, palette, pixels);
      final big = withDetails(pixels, _wide, _high, b.details, inks);
      for (var y = 0; y < petHeight; y++) {
        final to = (row * petHeight + y) * across + i * petWidth;
        out.setRange(to, to + petWidth, big, y * petWidth);
      }
    }
  }
  return out;
}

typedef _Toy = void Function(ToneBuffer);
typedef _Pose = (double, CatPlay, _Toy?);

/// La imagen [i] de lo que está haciendo: el momento, la postura y lo que lleva delante.
_Pose _pose(SceneState s, PetMood mood, int i) {
  final cat = CatPlay()
    ..left = _left
    ..top = _top
    ..scale = _scale
    ..climb = 5
    ..near = true
    ..blink = i == 8
    // La cola da una vuelta entera: la última imagen enlaza con la primera.
    ..sway = i / petFrames;
  if (mood == PetMood.nap || mood == PetMood.rest && _dozing(s)) {
    if (_wet(s) || s.storm > .5) {
      // Mojándose no se duerme: se encoge con los ojos cerrados.
      return (2 + i * .3, cat..nod = i % 6 < 3 ? 0 : .7, null);
    }
    // Una respiración y las zetas, que tardan lo mismo.
    return (i * 3.4 / petFrames, cat..drowsy = true, null);
  }
  return switch (mood) {
    PetMood.love => _love(cat, i),
    PetMood.butterfly => _butterfly(cat, i),
    PetMood.yarn => _yarn(s, cat, i),
    PetMood.fish => _fish(s, cat, i),
    PetMood.wantsFish ||
    PetMood.wantsYarn ||
    PetMood.wantsLove ||
    PetMood.gift => _wish(s, cat, mood, i),
    _ => _rest(s, cat, i),
  };
}

/// Lo que cuenta el tiempo que hace o, si no hace nada de particular, su rutina.
_Pose _rest(SceneState s, CatPlay cat, int i) {
  // El rayo, erizado, escondido y otra vez arriba.
  if (s.storm > .5) {
    return (
      const [0.0, .12, .24, .5, .9, 1.25, 1.7, 2.4, 3.1, 4.5, 4.75, 5.0][i],
      cat,
      null,
    );
  }
  // Con racha, el paraguas del revés y la sacudida; si no, lo que tarda en mecerse.
  if (s.rain > .4 && s.gust > .1) return (8.6 + i * .43, cat, null);
  if (s.rain > .4) return (i * math.pi * 2 / 1.4 / petFrames, cat, null);
  if (s.heat > .5) return (i * 2.513 / petFrames, cat, null);
  if (s.freeze > .5) return (i * .3, cat, null);
  // Las cuatro primeras imágenes son de calma: la cola va de un lado a otro, y el widget las
  // repite de ida y vuelta. En las demás, el gesto, y la cola vuelve a su sitio.
  cat.sway = i < 4 ? .036 + i / 6 : .536 + (i - 3) / 18;
  if (s.hour >= 7 && s.hour < 10 && s.night < .5) {
    // Da los buenos días: la zarpa sube, saluda y baja.
    const paw = [0.0, 0.0, 0.0, 0.0, .5, .8, .95, .95, .8, .8, .95, .4];
    final wave = paw[i] > .7, out = (i ~/ 2).isEven;
    return (
      2 + i * .1,
      cat
        ..gaze = 0
        ..nod = wave ? (out ? .7 : 1.4) : 0
        ..reachFor(paw[i], _left - (out ? 1 : 3), _top + 8),
      null,
    );
  }
  if (s.fair > .5 && s.mask < .5 && s.smog < .5 && s.night < .3) {
    // Llega la mariposa, se posa, zarpa arriba y se va. En la calma aún no ha llegado.
    const visit = [6.1, 7.2, 8.1, 10.0, 10.9, 11.3, 12.1, 13.0];
    return (i < 4 ? 5.4 : visit[i - 4], cat, null);
  }
  // Mira a un lado, mueve una oreja y mira al otro.
  return (
    2 + i * .1,
    cat
      ..gaze = const [0, 0, 0, 0, -1, -1, 0, 0, 1, 1, 1, 0][i]
      ..flick = i == 6,
    null,
  );
}

/// Aprieta la cabeza contra la mano, y sube un corazón.
_Pose _love(CatPlay cat, int i) {
  const press = [0.0, .7, 1.4, .7, 0.0, .7, 1.4, .7, 0.0, 0.0, 0.0, 0.0];
  cat
    ..gaze = const [0, 0, 1, 1, 0, 0, -1, -1, 0, 0, 0, 0][i]
    ..nod = press[i];
  if (i > 0 && i < 10) cat.stroke(i / 10);
  return (2 + i * .2, cat, null);
}

/// La mariposa entra, zarpazo y se escapa por el otro lado.
_Pose _butterfly(CatPlay cat, int i) {
  const path = [
    (-4.0, 26.0),
    (1.0, 29.0),
    (5.0, 27.0),
    (8.0, 31.0),
    (9.0, 36.0),
    (9.0, 38.0),
    (13.0, 31.0),
    (22.0, 25.0),
    (33.0, 23.0),
    (44.0, 26.0),
    (55.0, 23.0),
  ];
  if (i < path.length) {
    final (x, y) = path[i];
    cat
      ..follow(x, y)
      ..reachFor(const {3: .4, 4: .8, 5: 1.0, 6: .6}[i] ?? 0, x, y);
  }
  return (i * .2, cat, null);
}

/// El ovillo entra rodando, zarpazo, bota y se vuelve por donde vino.
_Pose _yarn(SceneState s, CatPlay cat, int i) {
  const path = [
    (-3.0, 0.0),
    (2.0, 0.0),
    (6.0, 0.0),
    (9.0, 0.0),
    (10.0, 0.0),
    (10.0, 0.0),
    (7.0, 7.0),
    (4.0, 11.0),
    (1.0, 8.0),
    (-2.0, 1.0),
    (-6.0, 0.0),
  ];
  cat.busy = true;
  if (i >= path.length) return (2 + i * .2, cat, (_) {});
  final (x, up) = path[i];
  final y = _ground - 4 - up;
  cat
    ..follow(x, y)
    ..reachFor(const {3: .5, 4: .8, 5: 1.0, 6: .7, 7: .3}[i] ?? 0, x, y);
  return (2 + i * .2, cat, (b) => _ball(b, s, x, y, x * .5));
}

/// El pez cae en su cuenco, se lo come y se relame.
_Pose _fish(SceneState s, CatPlay cat, int i) {
  const fall = {0: 26.0, 1: 34.0, 2: 45.0, 3: 55.0};
  final rows = i < 6
      ? _whole
      : i < 9
      ? _half
      : _bones;
  final y = fall[i] ?? 56.0;
  // Baja la cabeza hasta el cuenco dos veces.
  final eat = const <double>[0, 0, 0, 0, .6, 1, .4, 1, .8, 0, 0, 0][i];
  cat
    ..busy = true
    ..gaze = i > 8 ? 0 : -1
    ..nod = eat * 5
    ..lean = -eat * 3;
  if (i > 8) cat.stroke(const [.3, .6, .9][i - 9]);
  return (
    2 + i * .2,
    cat,
    (b) {
      _stamp(b, rows, 5, y.round(), s);
      _bowl(b, s);
    },
  );
}

/// Pide algo: mira lo que le falta, da unos golpecitos y encima le sale el bocadillo.
_Pose _wish(SceneState s, CatPlay cat, PetMood mood, int i) {
  // Sin nada en el suelo: mimos, o un regalo por abrir.
  final love = mood == PetMood.wantsLove || mood == PetMood.gift;
  const pat = <double>[0, 0, 0, 0, .3, .55, .3, .55, .3, 0, 0, 0];
  cat
    ..busy = !love
    ..gaze = i > 1 && i < 10 && !love ? -1 : 0
    ..flick = i == 11
    ..nod = i > 2 && i < 10 ? .7 : 0
    ..reachFor(love ? 0 : pat[i], 8, _ground - 4);
  // A quien pide mimos se le va la cabeza de lado a lado.
  if (love) cat.gaze = const [0, 0, 1, 1, 1, 0, 0, -1, -1, -1, 0, 0][i];
  return (
    2 + i * .3,
    cat,
    (b) {
      if (mood == PetMood.wantsFish) _bowl(b, s);
      if (mood == PetMood.wantsYarn) {
        _ball(b, s, 9 - pat[i] * 3, _ground - 4, 2 - pat[i] * 2);
      }
      _bubble(b, switch (mood) {
        PetMood.wantsFish => _fishSign,
        PetMood.wantsYarn => _yarnSign,
        PetMood.gift => _giftSign,
        _ => _heartSign,
      }, i % petFrames < 6 ? 0 : 1);
    },
  );
}

const _fishSign = [
  '...........',
  '#...####...',
  '##.######..',
  '########.#.',
  '##########.',
  '##.######..',
  '#...####...',
];
const _yarnSign = [
  '...#####...',
  '..##.##.#..',
  '..#.##.##..',
  '..##.##.#..',
  '..#.##.##..',
  '...#####...',
  '........###',
];
const _heartSign = [
  '..##...##..',
  '.####.####.',
  '.#########.',
  '.#########.',
  '..#######..',
  '....###....',
  '.....#.....',
];

const _giftSign = [
  '..##...##..',
  '...##.##...',
  '.####.####.',
  '.####.####.',
  '...........',
  '.####.####.',
  '.####.####.',
];

/// Cojín mullido bajo Cala, con un ribete.
void _cushion(ToneBuffer b, SceneState s) {
  const x = 33.0, y = _ground + 2.5, wide = 20.0, tall = 4.5;
  final light = lerp(.92, .76, s.night);
  bool inside(double u, double v) => u * u * u * u + v * v < 1;
  for (final edge in const [true, false]) {
    for (var j = -tall.ceil(); j <= tall; j++) {
      for (var i = -wide.ceil(); i <= wide; i++) {
        final u = i / wide, v = j / tall;
        if (!inside(u, v)) continue;
        if (edge) {
          b.rect(x + i - 1, y + j - 1, 3, 3, 0);
          continue;
        }
        // Se funde de un lado al otro; bajo el ribete, un tono menos.
        final dark = smoothstep(-1.1, 1.3, u * .9 + v * .5);
        b.put(x + i, y + j, light * (1 - dark * .75) * (j == 1 ? .6 : 1));
      }
    }
  }
}

/// La caja de cartón donde duerme: delante de él, con las solapas abiertas.
void _box(ToneBuffer b, SceneState s) {
  const x = 14, y = 62, wide = 38, tall = 11;
  final light = lerp(.84, .66, s.night);
  b.rect(x - 1, y - 1, wide + 2, tall + 2, 0);
  for (var j = 0; j < tall; j++) {
    for (var i = 0; i < wide; i++) {
      final dark = smoothstep(-.1, 1.2, i / wide * .8 + j / tall * .35);
      // La cinta de embalar, en medio, y el canto, claro.
      final tape = i > 16 && i < 21 && j < 5;
      final tone = light * (1 - dark * .65);
      b.put(x + i, y + j, j == 0 ? tone + .15 : tone * (tape ? .6 : 1));
    }
  }
  // Las solapas, hacia fuera: una a la luz y otra en sombra.
  for (var i = 0; i < 6; i++) {
    b
      ..rect(x - 1 - i, y - 1 + i ~/ 2, 1, 4, 0)
      ..rect(x - 1 - i, y + i ~/ 2, 1, 2, light)
      ..rect(x + wide + i, y - 1 + i ~/ 2, 1, 4, 0)
      ..rect(x + wide + i, y + i ~/ 2, 1, 2, light * .45);
  }
}

/// Bocadillo claro con el dibujo en oscuro, a la izquierda de la cabeza.
void _bubble(ToneBuffer b, List<String> sign, int down) {
  const x = 4, wide = 15, tall = 11;
  final y = 18 + down;
  for (final (edge, tone) in const [(1, 0.0), (0, 1.0)]) {
    b
      ..rect(x + 1 - edge, y - edge, wide - 2 + edge * 2, tall + edge * 2, tone)
      ..rect(x - edge, y + 1 - edge, wide + edge * 2, tall - 2 + edge * 2, tone)
      // La punta, hacia Cala.
      ..rect(x + 10 - edge, y + tall, 4 + edge * 2, 1 + edge, tone)
      ..rect(x + 12 - edge, y + tall + 1, 3 + edge * 2, 1 + edge, tone);
  }
  b.bitmap(sign, x + 2, y + 2, 0);
}

/// El cuenco, a sus pies: claro a la izquierda y en sombra a la derecha.
void _bowl(ToneBuffer b, SceneState s) {
  const x = 3, y = 62, rows = [17, 15, 15, 13, 11];
  final light = lerp(.96, .86, s.night);
  for (final edge in const [true, false]) {
    for (final (j, wide) in rows.indexed) {
      final from = x + (17 - wide) ~/ 2;
      for (var i = 0; i < wide; i++) {
        if (edge) {
          b.rect(from + i - 1, y + j - 1, 3, 3, 0);
        } else {
          final dark = smoothstep(.35, 1, (from + i - x) / 17);
          b.put(from + i, y + j, j == 0 ? light : light * (.8 - dark * .45));
        }
      }
    }
  }
}

/// El ovillo, con su hebra; [turn] es lo que ha rodado.
void _ball(ToneBuffer b, SceneState s, double x, double y, double turn) {
  final light = lerp(.96, .86, s.night);
  // La hebra, del suelo a la bola.
  for (var j = 0; j < 12; j++) {
    final t = j / 11;
    b.put(
      lerp(-3, x, t),
      lerp(_ground + 1, y + 3, t) + math.sin(t * math.pi * 2 + turn) * 1.2,
      light,
    );
  }
  b
    ..disc(x, y, 5, 5, 0)
    ..disc(x, y, 4, 4, light);
  // Redondo: la sombra, abajo a la derecha.
  for (var j = -4; j < 4; j++) {
    for (var i = -4; i < 4; i++) {
      final u = (i + .5) / 4, v = (j + .5) / 4;
      if (u * u + v * v > 1) continue;
      final dark = smoothstep(-.1, 1.3, u * .6 + v * .8);
      b.put(x + i, y + j, light * (1 - dark * .55));
    }
  }
  // Las vueltas de la lana, que giran al rodar.
  final cos = math.cos(turn), sin = math.sin(turn);
  for (var j = -2; j <= 2; j++) {
    for (final off in const [-1, 1]) {
      b.put(x - .5 + j * cos - off * sin, y - .5 + j * sin + off * cos, .4);
    }
  }
}

const _whole = [
  '#....####....',
  '##.########..',
  '#########o##.',
  '#############',
  '############.',
  '##.########..',
  '#....####....',
];
const _half = [
  '#.....###....',
  '##.#.#####...',
  '.#.#.####o##.',
  '#############',
  '.#.#.#######.',
  '##.#.#####...',
  '#.....###....',
];
const _bones = [
  '#............',
  '##.#.#.#.##..',
  '.#.#.#.#.#o#.',
  '#############',
  '.#.#.#.#.###.',
  '##.#.#.#.##..',
  '#............',
];

/// Un pez, entero o a medias, con borde, panza en sombra y unas escamas.
void _stamp(ToneBuffer b, List<String> rows, int x, int y, SceneState s) {
  final light = lerp(.96, .86, s.night);
  for (final edge in const [true, false]) {
    for (final (j, row) in rows.indexed) {
      for (var c = 0; c < row.length; c++) {
        if (row[c] == '.') continue;
        final px = x + c, py = y + j;
        if (edge) {
          b.rect(px - 1, py - 1, 3, 3, 0);
        } else {
          final v = j / (rows.length - 1);
          final scale = c > 3 && c < 8 && (c + j).isEven ? .12 : 0.0;
          b.put(
            px,
            py,
            row[c] == 'o' ? 0 : light - smoothstep(.4, 1, v) * .4 - scale,
          );
        }
      }
    }
  }
}

/// Cielo, un sol o una luna grandes por detrás del gato, y el mar.
ToneBuffer _backdrop(SceneState s) {
  final b = ToneBuffer(_wide, _high);
  final Scenery(:noise, :stars) = _scenery;
  paintSky(b, s, noise);
  paintStars(b, s, stars);
  const x = 34.0, y = 44.0, r = 20.0;
  // Con mal tiempo es un claro entre las nubes: el gato siempre se distingue.
  final hidden = [s.cover, s.fog, s.rain, s.snow].reduce(math.max);
  final bright = lerp(1, lerp(.7, .5, s.night), math.min(1, hidden));
  // Cerca del horizonte, si hay nubes, unos jirones cruzan el disco.
  final wisps = smoothstep(.15, .4, s.cloud) * (1 - math.min(1, hidden));
  double shred(int i, int j) =>
      wisps *
      smoothstep(.56, .66, noise.soft(i * 1.6 + 40, j * 13)) *
      smoothstep(y - 12, y + 4, j.toDouble());
  for (var j = 0; j < _high; j++) {
    for (var i = 0; i < _wide; i++) {
      final d =
          math.sqrt(math.pow(i + .5 - x, 2) + math.pow(j + .5 - y, 2)) / r;
      if (d < 1) {
        // Los mares de la luna.
        final spot = noise.soft(i * 5, j * 5) > .62 ? .22 * s.night : 0.0;
        final disc = bright - spot - d * d * d * .08 - shred(i, j) * .3;
        // Tras las nubes no es un disco: es un claro que se funde con ellas.
        final soft = math.min(1.0, hidden) * smoothstep(.35, 1, d);
        final around = math.min(1.0, b.tones[j * _wide + i] + .4 * bright);
        b.put(i, j, lerp(disc, around, soft));
      } else if (d < 2.1) {
        b.add(i, j, (1 - (d - 1) / 1.1) * .4 * bright - shred(i, j) * .1);
      }
    }
  }
  paintClouds(b, s, _scenery, null);
  final sky = Float32List.fromList(b.tones);
  _far(b, s, noise);
  // La tierra coge volumen: textura, bruma al pie y luz por el lado del astro.
  for (var j = 0; j < _shore; j++) {
    for (var i = 0; i < _wide; i++) {
      final p = j * _wide + i;
      if (b.tones[p] == sky[p] || b.tones[p] > .9) continue;
      final grain = (noise.soft(i * 11, j * 11) - .5) * .22;
      final haze = smoothstep(_shore - 16, _shore.toDouble(), j.toDouble());
      final near = 1 - smoothstep(12, 34, (i - x).abs());
      b.tones[p] =
          (b.tones[p] +
                  (grain + haze * .12 + near * .14) * lerp(1, .6, s.night))
              .clamp(.04, .9);
    }
  }
  // El agua: clara en el horizonte y con olas más grandes cuanto más cerca.
  for (var j = _shore; j < _high; j++) {
    final deep = (j - _shore) / (_high - _shore);
    for (var i = 0; i < _wide; i++) {
      final n = noise.soft(i * lerp(3.4, 1.6, deep), j * lerp(34, 17, deep));
      final body =
          lerp(.5, .3, deep) * lerp(1, .5, s.night) +
          (n - .5) * lerp(.24, .44, deep);
      // El reflejo se ensancha y se rompe hacia el espectador.
      final off = (i + .5 - x).abs() / lerp(11, 21, deep);
      final spark = noise.soft(i * 2.6 + 70, j * 37);
      final lit = off < 1 && spark > .34 + off * .3;
      b.put(
        i,
        j,
        lit
            ? bright - .06 - off * .2
            : j == _shore
            ? body + .16
            : body,
      );
    }
  }
  return b;
}

/// Donde se sienta: la roca, el monte o el trigal, o una azotea en la ciudad.
void _seat(ToneBuffer b, SceneState s) {
  final before = Float32List.fromList(b.tones);
  _shape(b, s.land.kind);
  _model(b, s, before);
}

/// Da bulto a lo recién dibujado: textura que se pierde hacia abajo y un filo de luz.
void _model(ToneBuffer b, SceneState s, Float32List before) {
  final t = b.tones, noise = _scenery.noise;
  final light = lerp(.42, .3, s.night), roof = s.land.kind == LandKind.city;
  for (var x = 0; x < _wide; x++) {
    var depth = -1;
    for (var y = _shore - 12; y < _high; y++) {
      final p = y * _wide + x;
      if (t[p] != 0 || before[p] == 0) {
        depth = -1;
        continue;
      }
      depth++;
      // Por el centro le llega más luz.
      final near = 1 - smoothstep(8, 34, (x - 34).abs().toDouble());
      // Al pie de Cala, su sombra.
      final under = 1 - smoothstep(9, 17, (x - 33).abs().toDouble());
      if (depth == 0) {
        t[p] = light * (.6 + near * .5);
      } else if (y >= _ground - 3) {
        // La luz cae desde arriba y se funde hacia abajo y a los lados.
        final fall = 1 - smoothstep(0, 13, depth.toDouble());
        final grain = roof
            ? ((y - _ground).floor() % 4 == 0 ||
                      (x + (y - _ground).floor() ~/ 4 * 4) % 8 == 0
                  ? -.12
                  : 0.0)
            : (noise.soft(x * 5, y * 11) - .5) * .3;
        final shade = under * (1 - smoothstep(1, 6, y - _ground)) * .5;
        t[p] = math.max(
          0,
          light * fall * (.5 + near * .5) * (1 - shade) + grain * fall,
        );
      }
    }
  }
}

/// La silueta del asiento.
void _shape(ToneBuffer b, LandKind kind) {
  if (kind == LandKind.city) {
    // La chimenea de la azotea, con su remate.
    b
      ..rect(_left - 6, _ground - 1, 45, 3, 0)
      ..rect(_left - 3, _ground, 39, _high - _ground, 0)
      ..rect(0, _ground + 8, _wide, _high - _ground, 0);
    return;
  }
  b
    ..disc(_wide * .5, _ground + 21, 44, 24, 0)
    ..rect(_left + 2, _ground - 3, 14 * _scale, 8, 0);
  if (const {
    LandKind.mountain,
    LandKind.north,
    LandKind.forest,
  }.contains(kind)) {
    // Dos abetos a los lados.
    for (final (x, top, size) in const [(4, 50, 26), (61, 55, 21)]) {
      for (var j = 0; j < size; j++) {
        final half = (.5 + j / size * 5) * (.55 + (j / 5 % 1) * .7);
        b.rect(x - half, top + j, half * 2, 1, 0);
      }
    }
  }
  if (kind == LandKind.country || kind == LandKind.canals) {
    // Espigas, que se inclinan un poco.
    for (final (x, top) in const [
      (2, 60),
      (6, 63),
      (10, 66),
      (55, 66),
      (59, 62),
      (62, 65),
    ]) {
      b
        ..line(x, 78, x + 1, top + 4, 0)
        ..rect(x, top, 2, 5, 0)
        ..put(x + 2, top - 1, 0);
    }
  }
}

/// La tierra del fondo, la del paisaje que toque. Lo alto va a los lados: así no
/// tapa la luz que recorta al gato.
void _far(ToneBuffer b, SceneState s, Noise noise) {
  double tone(double day, double night) => lerp(day, night, s.night);
  final Landscape(:kind, :size, :height, :season) = s.land;
  switch (kind) {
    case LandKind.cove:
      // Un islote a la izquierda y el cabo con el faro a la derecha.
      for (final (cx, half, up) in const [(1, 15, 17), (65, 14, 15)]) {
        for (
          var x = math.max(0, cx - half);
          x < math.min(_wide, cx + half);
          x++
        ) {
          final t = ((x - cx) / half).abs();
          final h = math.pow(1 - t, .8) * up + (noise.soft(x * 14, 3) - .5) * 5;
          for (var y = (_shore - h).round(); y < _shore; y++) {
            final n = noise.soft(x * 14, y * 9) - .5;
            b.put(x, y, tone(.36, .14) + n * .3);
          }
        }
      }
      for (var y = 28; y < 46; y++) {
        b.rect(59, y, 4, 1, (y ~/ 4).isOdd ? tone(.24, .1) : tone(.8, .4));
      }
      b
        ..rect(58, 28, 1, 18, tone(.2, .06))
        ..rect(58, 27, 6, 1, tone(.12, .05))
        ..rect(59, 24, 4, 3, lerp(.6, .97, s.night))
        ..rect(59, 22, 4, 2, tone(.12, .05));
      // De día, los montantes sujetan la cúpula; de noche los borra la luz.
      if (s.night < .5) {
        b
          ..rect(59, 24, 1, 3, .12)
          ..rect(62, 24, 1, 3, .12);
      }
    case LandKind.city:
      // Más altos cuanta más gente. (x, ancho, alto)
      final tall = .55 + size * .15;
      for (final (i, (x, w, h)) in const [
        (0, 6, 22),
        (6, 6, 30),
        (12, 5, 15),
        (17, 7, 8),
        (24, 8, 6),
        (32, 7, 7),
        (39, 7, 6),
        (46, 6, 9),
        (52, 5, 13),
        (57, 7, 30),
      ].indexed) {
        final rise = h > 10 ? h * tall : h.toDouble();
        final top = (_shore - rise).round();
        b
          ..rect(x, top, w, _shore - top, tone(i.isEven ? .46 : .36, .13))
          // El filo que mira a la luz del centro.
          ..rect(x < 30 ? x + w - 1 : x, top, 1, _shore - top, tone(.66, .3));
        for (var y = top + 2; y < _shore - 1; y += 3) {
          for (var c = x + 1; c < x + w - 1; c += 2) {
            final on = noise.at(c * 31, y * 17) < lerp(0, .45, s.night);
            b.put(c, y, on ? .95 : tone(.2, .07));
          }
        }
      }
    case LandKind.mountain || LandKind.north || LandKind.ice:
      final snow = kind == LandKind.ice
          ? 1.4
          : season == Season.winter
          ? .8
          : .28 + height * .16;
      final steep = kind == LandKind.north ? 1.6 : 1.0;
      for (final (px, py, slope) in [(3, 38, 1.1 * steep), (61, 27, steep)]) {
        for (var x = 0; x < _wide; x++) {
          final rough = (noise.soft(x * 9, px * 7) - .5) * 5;
          final top = py + (2 - height) * 2 + (x - px).abs() * slope + rough;
          final edge = top.round();
          for (var y = edge; y < _shore; y++) {
            final n = noise.soft(x * 11, y * 7) - .5;
            final white = (y - py) / (_shore - py) < snow + n * .5;
            // La ladera del centro recibe la luz.
            final lit = (px < 30) == (x > px);
            b.put(
              x,
              y,
              // A contraluz: la nieve, más oscura que el sol, y con un filo.
              y <= edge + 1
                  ? tone(.3, .12)
                  : white
                  ? tone(lit ? .7 : .56, lit ? .5 : .32)
                  : tone(lit ? .4 : .26, lit ? .2 : .1) + n * .2,
            );
          }
        }
      }
      if (kind == LandKind.ice) return;
      // El bosque de la orilla.
      for (var x = 0; x < _wide; x++) {
        final up = 2 + (noise.at(x * 37, 5) * 3).round() + (x % 3 == 0 ? 1 : 0);
        b.rect(x, _shore - up, 1, up, tone(.18, .06));
      }
    case LandKind.desert:
      // Dos dunas y una palmera.
      for (final (cx, up) in const [(4, 17), (62, 13)]) {
        for (var x = 0; x < _wide; x++) {
          final t = ((x - cx) / 30).clamp(-1.0, 1.0);
          final rise = math.pow(math.cos(t * math.pi / 2), 1.6) * up;
          for (var y = (_shore - rise).round(); y < _shore; y++) {
            final near = (cx < 30) == (x > cx + (y - 44) * .3);
            b.put(x, y, near ? tone(.7, .3) : tone(.48, .18));
          }
        }
      }
      _palm(b, 56, 52, 18, tone(.16, .05));
    case LandKind.jungle || LandKind.tropic:
      for (var x = 0; x < _wide; x++) {
        final away = (x - 32).abs() / 32, side = (x % 9) / 4.5 - 1;
        final top =
            _shore -
            4 -
            away * away * 11 -
            math.sqrt(math.max(0, 1 - side * side)) * 4;
        for (var y = top.round(); y < _shore; y++) {
          final n = noise.at(x * 7, y * 9);
          b.put(x, y, n > .6 ? tone(.44, .2) : tone(.3, .11));
        }
      }
      _palm(b, 7, 50, 15, tone(.16, .05));
      _palm(b, 56, 50, 20, tone(.16, .05));
    case LandKind.vineyard:
      // Hileras de cepas y cipreses a los lados.
      for (var x = 0; x < _wide; x++) {
        final away = (x - 32).abs() / 32;
        final top = _shore - 3 - away * away * 10;
        for (var y = top.round(); y < _shore; y++) {
          final vine = (x + (x < 32 ? y : -y)) % 4 < 2;
          b.put(x, y, vine ? tone(.32, .11) : tone(.66, .24));
        }
      }
      for (final (x, h) in const [(3, 17), (9, 12), (61, 18)]) {
        for (var j = 0; j < h; j++) {
          final half = math.sin((j + 1) / (h + 1) * math.pi) * 1.8;
          b.rect(x - half, 52 - h + j, half * 2, 1, tone(.16, .06));
        }
      }
    case LandKind.forest:
      // Abetos cada vez más altos hacia los lados, en dos planos.
      for (final (up, near, light, dark) in const [
        (17, 5, .46, .2),
        (10, 4, .22, .08),
      ]) {
        for (var x = 0; x < _wide; x++) {
          final away = (x - 32).abs() / 32;
          final tooth = 1 - ((x + near) % near / near * 2 - 1).abs();
          final h = 3 + away * away * up + tooth * near;
          b.rect(x, _shore - h, 1, h, tone(light, dark));
        }
      }
    case LandKind.atlantic:
      // Dos farallones con hierba en lo alto.
      for (final (cx, half, up) in const [(3, 13, 24), (62, 10, 30)]) {
        for (
          var x = math.max(0, cx - half);
          x < math.min(_wide, cx + half);
          x++
        ) {
          final t = ((x - cx) / half).abs();
          final h = (1 - t * t * t) * up + noise.at(x * 13, 5) * 2;
          final near = (x < cx) == (cx > 30);
          b
            ..rect(x, _shore - h, 1, h, near ? tone(.46, .2) : tone(.32, .1))
            ..rect(x, _shore - h, 1, 3, tone(.54, .22));
        }
      }
    case LandKind.steppe:
      // Lomas largas y una yurta.
      for (var x = 0; x < _wide; x++) {
        final away = (x - 32).abs() / 32;
        final top = _shore - 4 - away * away * 9;
        for (var y = top.round(); y < _shore; y++) {
          b.put(x, y, noise.at(x * 6, y) > .5 ? tone(.68, .26) : tone(.54, .2));
        }
      }
      for (final (x, y) in const [(6, 46), (59, 47)]) {
        b
          ..rect(x - 6, y, 12, 5, tone(.5, .4))
          ..rect(x - 6, y + 1, 12, 1, tone(.3, .12))
          ..rect(x - 5, y - 1, 10, 1, tone(.4, .34))
          ..rect(x - 3, y - 2, 6, 1, tone(.4, .34))
          ..rect(x - 1, y - 3, 3, 1, tone(.4, .34))
          ..rect(x - 1, y + 2, 2, 3, lerp(.2, .95, s.night));
      }
    case LandKind.plateau:
      // Volcanes a los lados y el salar delante.
      for (final (cx, up) in const [(3, 23), (61, 30)]) {
        for (var x = 0; x < _wide; x++) {
          final t = ((x - cx) / 27).abs();
          if (t >= 1) continue;
          final h = math.min(math.pow(1 - t, 1.4) * 1.15, 1) * up;
          final near = (x < cx) == (cx > 30);
          for (var y = (_shore - h).round(); y < _shore; y++) {
            final snow = (_shore - y) / up > .68 + (noise.at(x, 9) - .5) * .2;
            b.put(
              x,
              y,
              snow
                  ? tone(.72, .46)
                  : near
                  ? tone(.48, .2)
                  : tone(.34, .11),
            );
          }
        }
      }
      b.rect(0, _shore - 3, _wide, 3, tone(.84, .34));
    case LandKind.canals:
      // Casas estrechas a los lados y, en medio, los campos.
      b.rect(0, _shore - 3, _wide, 3, tone(.5, .16));
      for (final (i, (x, h)) in const [
        (0, 27),
        (7, 21),
        (50, 20),
        (57, 29),
      ].indexed) {
        final top = _shore - h,
            wall = i.isEven ? tone(.34, .12) : tone(.5, .17);
        b
          ..rect(x, top, 7, h, wall)
          ..rect(x + 1, top - 2, 5, 2, wall)
          ..rect(x + 2, top - 4, 3, 2, wall)
          ..rect(x + 2, top - 4, 3, 1, tone(.8, .36))
          ..rect(x + 6, top, 1, h, tone(.24, .07));
        for (var y = top + 2; y < _shore - 3; y += 4) {
          for (final c in const [1, 4]) {
            final on = noise.at((x + c) * 31, y * 17) < lerp(0, .5, s.night);
            b.rect(x + c, y, 1, 2, on ? .95 : tone(.16, .06));
          }
        }
      }
    case LandKind.savanna:
      // Hierba seca y una acacia a cada lado.
      for (var x = 0; x < _wide; x++) {
        final up = 4 + (noise.at(x * 37, 5) * 3).round();
        for (var y = _shore - up; y < _shore; y++) {
          b.put(x, y, noise.at(x * 6, y) > .5 ? tone(.7, .26) : tone(.52, .18));
        }
      }
      for (final (x, y, r) in const [(5, 41, 9), (60, 36, 10)]) {
        b
          ..rect(x, y, 1, _shore - y, tone(.18, .06))
          ..disc(x, y, r, 2.6, tone(.2, .07))
          ..disc(x, y - 2, r * .6, 2.2, tone(.2, .07));
      }
    case LandKind.rice:
      // Montes redondos a los lados y las terrazas delante.
      for (final (cx, half, up) in const [
        (2, 11, 26),
        (60, 10, 30),
        (47, 7, 12),
      ]) {
        for (
          var x = math.max(0, cx - half);
          x < math.min(_wide, cx + half);
          x++
        ) {
          final t = (x - cx) / half, h = math.pow(1 - t * t, .62) * up;
          final near = (t < 0) == (cx > 30);
          b.rect(x, _shore - h, 1, h, near ? tone(.52, .2) : tone(.36, .12));
        }
      }
      b
        ..rect(0, _shore - 3, _wide, 1, tone(.2, .06))
        ..rect(0, _shore - 2, _wide, 2, tone(.8, .3));
    case LandKind.country:
      for (var x = 0; x < _wide; x++) {
        final away = (x - 32).abs() / 32;
        final top = _shore - 3 - away * away * 9 - math.sin(x * .16) * 1.5;
        for (var y = top.round(); y < _shore; y++) {
          // Surcos, según la estación.
          final row = (y * 1.4 + x * .5) % 4 < 2;
          final (light, dark) = switch (season) {
            Season.summer => (.72, .56),
            Season.autumn => (.5, .32),
            Season.winter => (.6, .48),
            Season.spring => (.52, .4),
          };
          b.put(x, y, tone(row ? light : dark, row ? .2 : .13));
        }
      }
      // Cipreses a los lados, lejos de la cola.
      for (final (x, h) in const [(4, 13), (9, 10), (62, 12)]) {
        for (var j = 0; j < h; j++) {
          final half = math.sin((j + 1) / (h + 1) * math.pi) * 1.6;
          b.rect(x - half, 52 - h + j, half * 2, 1, tone(.16, .06));
        }
      }
  }
}

/// Palmera a contraluz.
void _palm(ToneBuffer b, double x, double base, double size, double tone) {
  b.line(x, base - size, x, base + 5, tone);
  for (final a in const [-.3, .3, .9, 2.2, 2.8, 3.4]) {
    for (var t = 0.0; t <= 1; t += .1) {
      b.put(
        x + math.cos(a) * 7 * t,
        base - size - math.sin(a) * 5 * t + t * t * 4,
        tone,
      );
    }
  }
}

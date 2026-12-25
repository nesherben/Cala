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

/// El gato de cerca, para el widget de la mascota. En una sola tira, de izquierda a
/// derecha: [petFrames] imágenes en reposo y otras tantas de cada juego, en este orden:
/// mimos, mariposa, ovillo, pez y siesta. El mismo orden que en `PetWidget.kt`.
///
/// Va al doble de tamaño, para que quepan los detalles finos.
const petWidth = _wide * 2, petHeight = _high * 2, petFrames = 4, petMoods = 6;
const _wide = 64, _high = 80;

/// Donde empieza el agua.
const _shore = 58;

const _left = 18.0, _ground = 66.0, _scale = 1.5, _top = _ground - 22 * _scale;

final _scenery = Scenery();

Uint32List petStrip(SceneState state) {
  const across = petWidth * petFrames * petMoods;
  final out = Uint32List(across * petHeight);
  final back = _backdrop(state), b = ToneBuffer(_wide, _high);
  final pixels = Uint32List(_wide * _high);
  final palette = ScenePalette.forState(state), inks = paletteInks(palette);
  var frame = 0;
  void shoot(double seconds, CatPlay play, [_Toy? toy]) {
    b.tones.setAll(0, back.tones);
    b.details.clear();
    paintPrecipitation(b, state, _scenery.drops, seconds);
    _seat(b, state);
    paintCat(b, state, seconds, _left, _top, _scale, play);
    if (toy != null) {
      toy(b);
    } else if (play.visible) {
      paintLure(b, state, seconds, play);
    }
    dither(b, palette, pixels);
    final big = withDetails(pixels, _wide, _high, b.details, inks);
    for (var y = 0; y < petHeight; y++) {
      out.setRange(
        y * across + frame * petWidth,
        y * across + (frame + 1) * petWidth,
        big,
        y * petWidth,
      );
    }
    frame++;
  }

  CatPlay cat() => CatPlay()
    ..left = _left
    ..top = _top
    ..scale = _scale;
  // Una vuelta de la cola o, de noche y dormido, una respiración.
  final calm = cat()..still = true;
  final asleep = calm.asleep(
    night: state.night > .5,
    wet: state.rain > .4 || state.snow > .4,
  );
  final moments = asleep ? null : _moments(state);
  for (var i = 0; i < petFrames; i++) {
    // Con un estado propio (E10), sus cuatro momentos; si no, posa.
    shoot(
      moments?[i] ?? i * (asleep ? .85 : 1.2),
      moments == null ? calm : cat(),
    );
  }
  // Mimos: el corazón sube sin llegar a la hora ni a los grados.
  final love = cat()..tap(_left + 10, _top + 14);
  for (var i = 0; i < petFrames; i++) {
    love.tick(i == 0 ? .1 : .2);
    shoot(i * .42, love);
  }
  // La mariposa llega, zarpazo y se escapa por encima.
  final play = cat()
    ..start(8, 28)
    ..x = 8
    ..y = 28
    ..move(_left - 5, _top + 12);
  shoot(0, play);
  var time = 0.0;
  while (play.reach < .95 && time < 3) {
    play.tick(.05);
    time += .05;
  }
  // Justo cuando la alcanza.
  play
    ..x = 9
    ..y = _top + 5;
  shoot(time, play);
  play.move(50, 24);
  for (var i = 2; i < petFrames; i++) {
    for (var j = 0; j < 6; j++) {
      play.tick(.05);
    }
    shoot(time + i * .3, play);
  }
  _yarnGame(state, cat, shoot);
  _fishGame(state, cat, shoot);
  // De tanto jugar, un rato hecho un ovillo. Mojándose no se duerme: cierra los ojos.
  final tired = cat()..tick(100);
  if (state.storm > .5 ||
      !tired.asleep(
        night: state.night > .5,
        wet: state.rain > .4 || state.snow > .4,
      )) {
    tired.tap(_left + 10, _top + 14);
  }
  for (var i = 0; i < petFrames; i++) {
    shoot(1 + i * .85, tired);
  }
  return out;
}

typedef _Toy = void Function(ToneBuffer);
typedef _Shoot = void Function(double, CatPlay, [_Toy?]);

/// Con la vista en [x], [y], y la pata si llega hasta allí.
CatPlay _eye(CatPlay cat, double x, double y, {required bool paw}) {
  // Con el juguete ya en su sitio: la pata va hacia él.
  cat
    ..start(x, y)
    ..x = x
    ..y = y;
  for (var t = 0.0; t < 3 && (paw ? cat.reach < .95 : t < .1); t += .05) {
    cat.tick(.05);
  }
  return cat;
}

/// El ovillo llega rodando, zarpazo, bota y se va soltando hebra.
void _yarnGame(SceneState s, CatPlay Function() cat, _Shoot shoot) {
  for (final (i, (x, y, paw)) in const [
    (5.0, _ground - 4, false),
    (12.0, _ground - 5, true),
    (7.0, _ground - 19, false),
    (4.0, _ground - 4, false),
  ].indexed) {
    shoot(i * .4, _eye(cat(), x, paw ? _top + 12 : y, paw: paw), (b) {
      final light = lerp(.96, .86, s.night);
      // La hebra, del suelo a la bola.
      for (var j = 0; j < 9; j++) {
        final t = j / 8;
        b.put(
          lerp(0, x, t),
          lerp(_ground + 1, y + 3, t) + math.sin(t * math.pi * 2 + i) * 1.5,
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
      for (var j = -2; j <= 2; j++) {
        final turn = i.isEven ? j : -j;
        b
          ..put(x + j, y + turn, .4)
          ..put(x + j + 2, y + turn, .4);
      }
    });
  }
}

/// Un pez a sus pies: lo mira, lo prueba y deja la raspa, tan contento.
void _fishGame(SceneState s, CatPlay Function() cat, _Shoot shoot) {
  const x = 2, y = 60;
  const whole = [
    '#....####....',
    '##.########..',
    '#########o##.',
    '#############',
    '############.',
    '##.########..',
    '#....####....',
  ];
  const half = [
    '#.....###....',
    '##.#.#####...',
    '.#.#.####o##.',
    '#############',
    '.#.#.#######.',
    '##.#.#####...',
    '#.....###....',
  ];
  const bones = [
    '#............',
    '##.#.#.#.##..',
    '.#.#.#.#.#o#.',
    '#############',
    '.#.#.#.#.###.',
    '##.#.#.#.##..',
    '#............',
  ];
  for (final (i, rows) in const [whole, whole, half, bones].indexed) {
    final play = i < 2
        ? _eye(cat(), 9, i == 1 ? _top + 14 : _ground - 4, paw: i == 1)
        : (cat()
            ..busy = true
            ..tap(_left + 10, _top + 14)
            ..tick(.3));
    shoot(i * .42, play, (b) {
      final light = lerp(.96, .86, s.night);
      for (final edge in const [true, false]) {
        for (final (j, row) in rows.indexed) {
          for (var c = 0; c < row.length; c++) {
            if (row[c] == '.') continue;
            final px = x + c, py = y + j;
            if (edge) {
              b.rect(px - 1, py - 1, 3, 3, 0);
            } else {
              // La panza, en sombra; y unas escamas.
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
    });
  }
}

/// Los cuatro segundos que mejor cuentan lo que hace el gato con este tiempo, o `null`
/// si solo posa.
List<double>? _moments(SceneState s) => switch (s) {
  // El rayo, erizado y dos veces escondido.
  _ when s.storm > .5 => const [.15, .8, 2.4, 3.1],
  // Con racha, el paraguas del revés y la sacudida.
  _ when s.rain > .4 && s.gust > .1 => const [4, 9.8, 10.6, 12.8],
  _ when s.rain > .4 => const [1, 1.6, 2.2, 2.8],
  _ when s.heat > .5 => const [.2, .7, 1.1, 1.6],
  _ when s.freeze > .5 => const [.3, .7, 1.1, 1.5],
  _ when s.fair > .5 && s.night < .3 && s.mask < .5 && s.smog < .5 => const [
    // Llega, se posa, zarpa arriba y se va.
    7.3,
    9.5,
    11,
    12,
  ],
  _ => null,
};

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
      if (depth == 0) {
        t[p] = light * (.45 + near * .55);
      } else if (y > _ground - 4) {
        final n = roof
            ? ((y - _ground).floor() % 3 == 0 || (x + y ~/ 3 * 3) % 6 == 0
                  ? .2
                  : 0.0)
            : smoothstep(.48, .74, noise.soft(x * 7, y * 13)) * .36;
        t[p] = n * (1 - depth / 16).clamp(0.0, 1.0) * lerp(1, .7, s.night);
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

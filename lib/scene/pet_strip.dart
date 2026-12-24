import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/landscape.dart';
import 'cat_play.dart';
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
/// derecha: [petFrames] imágenes en reposo, otras tantas con mimos y otras con la mariposa.
const petWidth = 64, petHeight = 80, petFrames = 4, petMoods = 3;

/// Donde empieza el agua.
const _shore = 58;

const _left = 18.0, _ground = 66.0, _scale = 1.5, _top = _ground - 22 * _scale;

final _scenery = Scenery();

Uint32List petStrip(SceneState state) {
  const across = petWidth * petFrames * petMoods;
  final out = Uint32List(across * petHeight);
  final back = _backdrop(state), b = ToneBuffer(petWidth, petHeight);
  final pixels = Uint32List(petWidth * petHeight);
  final palette = ScenePalette.forState(state);
  var frame = 0;
  void shoot(double seconds, CatPlay play) {
    b.tones.setAll(0, back.tones);
    paintPrecipitation(b, state, _scenery.drops, seconds);
    _seat(b, state);
    paintCat(b, state, seconds, _left, _top, _scale, play);
    if (play.visible) paintLure(b, state, seconds, play);
    dither(b, palette, pixels);
    for (var y = 0; y < petHeight; y++) {
      out.setRange(
        y * across + frame * petWidth,
        y * across + (frame + 1) * petWidth,
        pixels,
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
  return out;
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
    6.8,
    7.7,
    10,
    15,
  ],
  _ => null,
};

/// Cielo, un sol o una luna grandes por detrás del gato, y el mar.
ToneBuffer _backdrop(SceneState s) {
  final b = ToneBuffer(petWidth, petHeight);
  final Scenery(:noise, :stars) = _scenery;
  paintSky(b, s, noise);
  paintStars(b, s, stars);
  const x = 34.0, y = 44.0, r = 20.0;
  // Con mal tiempo es un claro entre las nubes: el gato siempre se distingue.
  final hidden = [s.cover, s.fog, s.rain, s.snow].reduce(math.max);
  final bright = lerp(1, lerp(.7, .5, s.night), math.min(1, hidden));
  for (var j = 0; j < petHeight; j++) {
    for (var i = 0; i < petWidth; i++) {
      final d =
          math.sqrt(math.pow(i + .5 - x, 2) + math.pow(j + .5 - y, 2)) / r;
      if (d < 1) {
        // Los mares de la luna.
        final spot = noise.soft(i * 5, j * 5) > .62 ? .22 * s.night : 0;
        b.put(i, j, bright - spot);
      } else if (d < 2.1) {
        b.add(i, j, (1 - (d - 1) / 1.1) * .4 * bright);
      }
    }
  }
  paintClouds(b, s, _scenery, null);
  _far(b, s, noise);
  for (var j = _shore; j < petHeight; j++) {
    for (var i = 0; i < petWidth; i++) {
      final n = noise.soft(i * 2.2, j * 21);
      final lit = (i - x).abs() < 17 && n > .52;
      b.put(i, j, lit ? bright : lerp(.36, .16, s.night) + (n - .5) * .3);
    }
  }
  return b;
}

/// Donde se sienta: la roca, el monte o el trigal, o una azotea en la ciudad.
void _seat(ToneBuffer b, SceneState s) {
  final kind = s.land.kind;
  if (kind == LandKind.city) {
    // La chimenea de la azotea, con su remate.
    b
      ..rect(_left - 6, _ground - 1, 45, 3, 0)
      ..rect(_left - 3, _ground, 39, petHeight - _ground, 0)
      ..rect(0, _ground + 8, petWidth, petHeight - _ground, 0);
    return;
  }
  b
    ..disc(petWidth * .5, _ground + 21, 44, 24, 0)
    ..rect(_left + 2, _ground - 3, 14 * _scale, 8, 0);
  if (kind == LandKind.mountain || kind == LandKind.north) {
    // Dos abetos a los lados.
    for (final (x, top, size) in const [(4, 50, 26), (61, 55, 21)]) {
      for (var j = 0; j < size; j++) {
        final half = (.5 + j / size * 5) * (.55 + (j / 5 % 1) * .7);
        b.rect(x - half, top + j, half * 2, 1, 0);
      }
    }
  }
  if (kind == LandKind.country) {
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
/// tapa la luz que recorta al gato. En la cala solo hay mar.
void _far(ToneBuffer b, SceneState s, Noise noise) {
  double tone(double day, double night) => lerp(day, night, s.night);
  final Landscape(:kind, :size, :height, :season) = s.land;
  switch (kind) {
    case LandKind.cove:
      return;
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
        for (var x = 0; x < petWidth; x++) {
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
              y == edge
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
      for (var x = 0; x < petWidth; x++) {
        final up = 2 + (noise.at(x * 37, 5) * 3).round() + (x % 3 == 0 ? 1 : 0);
        b.rect(x, _shore - up, 1, up, tone(.18, .06));
      }
    case LandKind.desert:
      // Dos dunas y una palmera.
      for (final (cx, up) in const [(4, 17), (62, 13)]) {
        for (var x = 0; x < petWidth; x++) {
          final t = ((x - cx) / 30).clamp(-1.0, 1.0);
          final rise = math.pow(math.cos(t * math.pi / 2), 1.6) * up;
          for (var y = (_shore - rise).round(); y < _shore; y++) {
            final near = (cx < 30) == (x > cx + (y - 44) * .3);
            b.put(x, y, near ? tone(.7, .3) : tone(.48, .18));
          }
        }
      }
      _palm(b, 60, 52, 18, tone(.16, .05));
    case LandKind.jungle || LandKind.tropic:
      for (var x = 0; x < petWidth; x++) {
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
      _palm(b, 60, 50, 20, tone(.16, .05));
    case LandKind.savanna:
      // Hierba seca y una acacia a cada lado.
      for (var x = 0; x < petWidth; x++) {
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
          x < math.min(petWidth, cx + half);
          x++
        ) {
          final t = (x - cx) / half, h = math.pow(1 - t * t, .62) * up;
          final near = (t < 0) == (cx > 30);
          b.rect(x, _shore - h, 1, h, near ? tone(.52, .2) : tone(.36, .12));
        }
      }
      b
        ..rect(0, _shore - 3, petWidth, 1, tone(.2, .06))
        ..rect(0, _shore - 2, petWidth, 2, tone(.8, .3));
    case LandKind.country:
      for (var x = 0; x < petWidth; x++) {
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

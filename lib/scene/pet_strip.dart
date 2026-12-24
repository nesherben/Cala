import 'dart:math' as math;
import 'dart:typed_data';

import 'cat_play.dart';
import 'dither.dart';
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
    b
      ..disc(petWidth * .5, _ground + 21, 44, 24, 0)
      ..rect(_left + 2, _ground - 3, 14 * _scale, 8, 0);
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
  for (var i = 0; i < petFrames; i++) {
    shoot(i * (asleep ? .85 : 1.2), calm);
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
  const shore = 58;
  for (var j = shore; j < petHeight; j++) {
    for (var i = 0; i < petWidth; i++) {
      final n = noise.soft(i * 2.2, j * 21);
      final lit = (i - x).abs() < 17 && n > .52;
      b.put(i, j, lit ? bright : lerp(.36, .16, s.night) + (n - .5) * .3);
    }
  }
  return b;
}

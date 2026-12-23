import 'dart:math' as math;

import '../noise.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';

/// Altura del borde del acantilado en cada columna.
double cliffTop(ToneBuffer b, Noise noise, num x) =>
    b.horizon -
    b.height * .15 * smoothstep(b.width * .46, b.width * .8, x.toDouble()) -
    noise.at((x * 2).toInt(), 9) * 3;

/// Columna del faro.
int lighthouseX(ToneBuffer b) => (b.width * .87).toInt();

/// Capa 8: velero que se mece.
void paintBoat(ToneBuffer b, double s) {
  final x = (b.width * .24 + math.sin(s * .05) * b.width * .08).toInt();
  final y =
      (b.horizon +
              (b.height - b.horizon) * .26 +
              (math.sin(s * 1.6) > 0 ? 1 : 0))
          .toInt();
  b.rect(x - 7, y, 15, 1, .95);
  b.rect(x - 6, y + 1, 13, 2, .08);
  b.rect(x, y - 13, 1, 13, .1);
  for (var j = 0; j < 11; j++) {
    b.rect(x + 2, y - 12 + j, j * .6 + 1, 1, .97);
    if (j > 3) {
      b.rect(
        (x - 1 - (j - 3) * .5).toInt(),
        y - 12 + j,
        (j - 3) * .5 + 1,
        1,
        .7,
      );
    }
  }
  for (var j = 0; j < 6; j++) {
    if ((j + s * 2).toInt().isOdd) {
      b.rect(x - 4 + j % 3, y + 4 + j, 8 - j, 1, .6);
    }
  }
}

/// Capa 9: acantilado con espuma en la base.
void paintCliff(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  final edge = lerp(.5, .26, s.night), rock = lerp(.3, .1, s.night);
  for (var x = (b.width * .46).toInt(); x < b.width; x++) {
    final top = cliffTop(b, noise, x).toInt();
    final bottom = b.horizon + 3 + (noise.at(x * 3, 70) * 4).toInt();
    for (var y = top; y < bottom; y++) {
      b.put(
        x,
        y,
        y < top + 2 ? edge : rock + (noise.at(x * 4, y * 2) - .5) * .42,
      );
    }
    for (var y = 0; y < 9; y++) {
      if (noise.at((x * 2 + seconds * 3).toInt(), y * 9) > .5) {
        b.put(x, bottom + y, .08);
      }
    }
    if (noise.at((x * 3 + seconds * 4).toInt(), 3) > .45) b.put(x, bottom, .9);
  }
}

const _houses = [
  (at: .5, w: 8, h: 6),
  (at: .555, w: 9, h: 9),
  (at: .62, w: 10, h: 8),
  (at: .685, w: 8, h: 11),
  (at: .735, w: 9, h: 7),
];

/// Capa 10: pueblo y cipreses. Ventanas encendidas de noche y con tormenta.
void paintVillage(ToneBuffer b, SceneState s, Noise noise) {
  final wall = lerp(.97, .5, s.night), shade = lerp(.68, .3, s.night);
  final window = s.night > .45 || s.storm > .5 ? 1.0 : .1;
  for (var n = 0; n < _houses.length; n++) {
    final (:at, :w, :h) = _houses[n];
    final x = (at * b.width).toInt();
    final y = cliffTop(b, noise, x + w / 2).toInt() - h + 4;
    b.rect(x, y, w, h, wall);
    b.rect(x + w - 3, y, 3, h, shade);
    for (var r = 0; r < 3; r++) {
      b.rect(x + r - 1, y - 1 - r, w + 2 - r * 2, 1, n.isOdd ? .2 : .42);
    }
    b.rect(x + 2, y + 2, 1, 2, window);
    if (n.isOdd) b.rect(x + 4, y + 2, 1, 2, window);
    if (h > 8) b.rect(x + 2, y + 6, 2, 3, .1);
  }
  for (final at in const [.6, .67, .79, .94, .97]) {
    final x = (at * b.width).toInt(), y = cliffTop(b, noise, x).toInt();
    for (var j = 0; j < 11; j++) {
      final half = math.min(2, j ~/ 3);
      b.rect(
        x - (j > 8 ? 0 : half),
        y - 9 + j,
        j > 8 ? 1 : half * 2 + 1,
        1,
        .04,
      );
    }
  }
}

/// Capa 11: faro. Luz y haz giratorio de noche, con niebla o con lluvia.
void paintLighthouse(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  const height = 30;
  final fx = lighthouseX(b);
  final base = cliffTop(b, noise, fx).toInt() + 2;
  final lampY = base - height - 3;
  for (var j = 0; j < height; j++) {
    final w = 3 + j / height * 2.4;
    for (var x = (-w).toInt(); x <= w; x++) {
      final tone = (j ~/ 6).isOdd
          ? (x > 1 ? .12 : .24)
          : (x > 1 ? lerp(.72, .4, s.night) : lerp(1, .7, s.night));
      b.put(fx + x, base - height + j, tone);
    }
  }
  final on = s.night > .3 || s.fog > .4 || s.rain > .4;
  b.rect(fx - 4, base - height - 1, 9, 1, .05);
  b.rect(fx - 2, lampY - 2, 5, 4, on ? 1 : .6);
  b.rect(fx - 3, lampY - 3, 7, 1, .05);
  b.rect(fx - 1, lampY - 5, 3, 2, .05);

  final lamp = [
    smoothstep(.3, .7, s.night),
    s.fog * .8,
    s.rain * .6,
  ].reduce(math.max);
  if (lamp <= .1) return;
  final dir = math.sin(seconds * .7);
  for (var x = 4; x < b.width * .9; x++) {
    if (x > b.width * .85 * dir.abs()) break;
    final px = (fx - x * dir.sign).toInt();
    final half = 1 + x * .09 * dir.abs();
    for (var y = (-half).toInt(); y <= half; y++) {
      if (lampY + y < b.horizon) {
        b.add(px, lampY + y - x * .05, lamp * .36 * (1 - x / b.width));
      }
    }
  }
}

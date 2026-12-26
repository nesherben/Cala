import 'dart:math' as math;

import '../../domain/landscape.dart';
import '../relief_map.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// Viñedo: colinas con olivos en cuadrícula, hileras de cepas y una finca entre cipreses.
class VineyardPainter extends LandBrush {
  VineyardPainter(super.b, super.noise);

  void paint() {
    _hills(20, 14, (.58, .3), 9);
    _hills(13, 9, (.48, .24), 71);
    _grove();
    soil(Cover.grass, _vines);
    umbrella(b.span * .485, 19, .55);
    cypress(b.span * .624, 17 * k);
    for (final (at, size) in const [
      (.735, 18.0),
      (.755, 15.0),
      (.945, 25.0),
      (.968, 22.0),
      (.99, 26.0),
    ]) {
      cypress(at * b.span, size * k);
    }
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
    _manor(b.span * .872);
  }

  void _hills(double up, double swing, Shade tone, double seed) {
    swell(
      0,
      (x) =>
          hy -
          (up +
                  math.sin(x / b.span * 7 + seed) * swing * .5 +
                  noise.soft(x * .8 / k, seed) * swing) *
              k,
      tone,
      seed,
    );
  }

  double _slope(double x) =>
      (15 + math.sin(x / b.span * 8 + 1.2) * 5 + noise.soft(x / k, 40) * 3) * k;

  /// Olivos: copas redondas y grises en filas, sobre tierra clara.
  void _grove() {
    for (var x = 0; x < b.span * .5; x++) {
      for (var y = (hy - _slope(x.toDouble())).floor(); y < hy; y++) {
        put(x, y, (.7, .34), ny: .06);
      }
    }
    for (var row = 0; row < 3; row++) {
      final r = (2.2 + row * .5) * k, step = (11 + row * 2) * k;
      for (var x = row * step * .45; x < b.span * .46; x += step) {
        final cy = hy - _slope(x) + (2 + row * 5.2) * k;
        for (var j = -r; j <= r; j++) {
          for (var i = -r * 1.25; i <= r * 1.25; i++) {
            if (i * i / 1.56 + j * j > r * r) continue;
            put(
              x + i,
              cy + j,
              j < -r * .2 ? (.44, .22) : (.24, .1),
              nx: i / r * .2,
              ny: -j / r * .14,
            );
          }
        }
        rect(x - .6 * k, cy + r * .8, 1.4 * k, 2.4 * k, (.1, .05));
      }
    }
  }

  /// Hileras de cepas que suben la ladera: verdes, rojizas en otoño y peladas en invierno.
  void _vines() {
    final (leaf, gap) = switch (b.land.season) {
      Season.autumn => (.5, .72),
      Season.winter => (.25, .7),
      Season.spring => (.42, .66),
      Season.summer => (.28, .66),
    };
    final wide = b.land.season == Season.winter ? 1.8 : 3.2;
    for (var x = (b.span * .42).floor(); x < b.width; x++) {
      final top = floor(x.toDouble());
      for (var y = top.floor(); y < hy; y++) {
        final depth = (y - top) / k;
        final across = (x / k + depth * .9) % 7;
        final vine = across < wide && depth > 1.5;
        final tone = vine ? leaf : gap;
        put(
          x,
          y,
          (tone, tone * .46),
          nx: vine ? (across / wide - .5) * .3 : 0,
          ny: .07,
        );
      }
    }
  }

  /// La casa grande, con su torre: las mismas paredes y tejados que las demás.
  void _manor(double at) {
    double r(double v) => (v * k).roundToDouble();
    final x = at.roundToDouble(), base = (floor(at) + 4 * k).roundToDouble();
    final tw = r(12), th = r(23), h = r(10);
    gabled((x, base - th, tw, th, base), floors: 8);
    gabled((x + tw - r(1), base - h, r(16), h, base), front: (.86, .42));
    settle(x, tw + r(15), base);
  }
}

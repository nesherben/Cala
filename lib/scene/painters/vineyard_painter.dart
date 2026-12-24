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
    _manor(b.span * .85);
  }

  void _hills(double up, double swing, Shade tone, double seed) {
    for (var x = 0; x < b.width; x++) {
      final h =
          (up +
              math.sin(x / b.span * 7 + seed) * swing * .5 +
              noise.soft(x * .8 / k, seed) * swing) *
          k;
      for (var y = (hy - h).floor(); y < hy; y++) {
        final n = (noise.soft(x * 3 / k, y * 4 / k) - .5) * .1;
        put(x, y, (tone.$1 + n, tone.$2 + n * .5));
      }
    }
  }

  double _slope(double x) =>
      (15 + math.sin(x / b.span * 8 + 1.2) * 5 + noise.soft(x / k, 40) * 3) * k;

  /// Olivos: copas redondas y grises en filas, sobre tierra clara.
  void _grove() {
    for (var x = 0; x < b.span * .5; x++) {
      for (var y = (hy - _slope(x.toDouble())).floor(); y < hy; y++) {
        final n = noise.at((x * 7 / k).round(), (y * 9 / k).round());
        put(x, y, (n > .6 ? .72 : .64, .33), ny: .06);
      }
    }
    for (var row = 0; row < 3; row++) {
      final r = (2 + row * .6) * k, step = (8.5 + row * 1.5) * k;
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
        rect(x, cy + r, 1, 1.4 * k, (.14, .06));
      }
    }
  }

  /// Hileras de cepas que suben la ladera: verdes, rojizas en otoño y peladas en invierno.
  void _vines() {
    final (leaf, gap) = switch (b.land.season) {
      Season.autumn => (.5, .72),
      Season.winter => (.36, .62),
      Season.spring => (.42, .66),
      Season.summer => (.28, .66),
    };
    final wide = b.land.season == Season.winter ? 1.4 : 2.6;
    for (var x = (b.span * .42).floor(); x < b.width; x++) {
      final top = floor(x.toDouble());
      for (var y = top.floor(); y < hy; y++) {
        final depth = (y - top) / k;
        final across = (x / k + depth * 1.3) % 5;
        final vine = across < wide && depth > 1.5;
        final n = noise.at((x * 7 / k).round(), (y * 9 / k).round());
        final tone = vine ? leaf + (n > .6 ? .12 : 0) : gap;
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

  /// La casa grande, con su torre.
  void _manor(double x) {
    final base = floor(x) + 4 * k;
    block(x, base, 19 * k, 12 * k, (.72, .42), (.6, .34), glass: .14);
    gable(x, base - 12 * k, 19 * k, 4.5 * k, (.27, .11));
    block(x + 3 * k, base, 9 * k, 23 * k, wall, (.74, .46), glass: .14);
    gable(x + 3 * k, base - 23 * k, 9 * k, 4 * k, (.27, .11), eaves: 1.2);
    rect(x + 14 * k, base - 5.5 * k, 3 * k, 5.5 * k, (.16, .07));
  }
}

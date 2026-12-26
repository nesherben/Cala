import 'dart:math' as math;

import '../../domain/landscape.dart';
import '../relief_map.dart';
import 'land_plan.dart';
import 'mountain_painter.dart';

/// Estepa: una cordillera lejana, lomas largas de hierba y yurtas.
class SteppePainter extends MountainPainter {
  SteppePainter(super.b, super.noise);

  @override
  void paint() {
    range();
    soil(Cover.grass, () => _swell(17, 13, .5, 5));
    soil(Cover.grass, () => _swell(7, 9, .62, 60));
    soil(Cover.grass, _bank);
    pine(b.span * .624, 17 * k);
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
    _yurt(b.span * .845, 25, 14);
  }

  double get _dry => switch (b.land.season) {
    Season.spring => -.12,
    Season.summer => 0,
    Season.autumn => .08,
    Season.winter => .12,
  };

  /// Una loma larga, de lado a lado.
  void _swell(double up, double swing, double tone, double seed) {
    final c = math.min(.8, tone + _dry);
    swell(
      0,
      (x) =>
          hy -
          (up +
                  math.sin(x / b.span * 5 + seed) * swing * .5 +
                  noise.soft(x * .5 / k, seed) * swing) *
              k,
      (c, c * .46),
      seed,
    );
  }

  void _bank() {
    final c = math.min(.8, .7 + _dry);
    swell((b.span * .42).floor(), floor, (c, c * .46), 30, folds: true);
  }

  /// La yurta grande.
  void _yurt(double x, double w, double h) =>
      yurt(x, floor(x + w * k / 2) + 3 * k - h * k, w * k, h * k);
}

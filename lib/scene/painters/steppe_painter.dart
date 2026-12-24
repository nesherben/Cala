import 'dart:math' as math;

import '../../domain/landscape.dart';
import '../relief_map.dart';
import '../scene_params.dart';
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
    for (var x = 0; x < b.width; x++) {
      final h =
          up +
          math.sin(x / b.span * 5 + seed) * swing * .5 +
          noise.soft(x * .5 / k, seed) * swing;
      _column(x, hy - h * k, tone);
    }
  }

  void _bank() {
    for (var x = (b.span * .42).floor(); x < b.width; x++) {
      _column(x, floor(x.toDouble()), .68);
    }
  }

  void _column(int x, double top, double tone) {
    for (var y = top.floor(); y < hy; y++) {
      final n = noise.at((x * 6 / k).round(), (y * 3 / k).round());
      final low = smoothstep(0, 1, (y - top) / (hy - top + 1)) * .12;
      final t = math.min(.74, tone + _dry - low + (n > .6 ? .08 : 0));
      put(x, y, (t, t * .46), ny: .07);
    }
  }

  /// La yurta grande.
  void _yurt(double x, double w, double h) =>
      yurt(x, floor(x + w * k / 2) + 3 * k - h * k, w * k, h * k);
}

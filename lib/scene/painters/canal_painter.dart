import '../../domain/landscape.dart';
import '../relief_map.dart';
import 'country_painter.dart';
import 'land_plan.dart';

/// Canales: campos de flores a rayas, casas estrechas con frontón y un molino.
class CanalPainter extends CountryPainter {
  CanalPainter(super.b, super.noise);

  @override
  void paint() {
    _trees();
    soil(Cover.grass, _flowers);
    _quay();
    for (final (i, at) in const [.03, .075, .345, .38, .415].indexed) {
      final x = at * b.span, size = (17 + i * 5 % 9) * k;
      grow(x, size, .13, () => poplar(x, size));
    }
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
    cypress(b.span * .624, 17 * k);
    mill();
    tree(b.span * .985, 15 * k, b.land.season);
  }

  /// El horizonte, bajo y recto: una línea de árboles y un campanario.
  void _trees() {
    for (var x = 0; x < b.width; x++) {
      final h =
          (9 + noise.soft(x * 3 / k, 20) * 7 + noise.at((x / k).round(), 7)) *
          k;
      for (var y = (hy - h).floor(); y < hy; y++) {
        put(x, y, (.52, .26));
      }
    }
    for (var j = 0.0; j < 26 * k; j++) {
      final half = j < 10 * k ? j * .16 : 1.8 * k;
      rect(b.span * .22 - half, hy - 26 * k + j, half * 2 + 1, 1, (.5, .25));
    }
  }

  /// Franjas de flores a lo largo del horizonte.
  void _flowers() {
    final bloom = b.land.season == Season.spring;
    for (var x = 0; x < b.span * .47; x++) {
      final up = (8.5 + noise.soft(x * .7 / k, 44) * 1.6) * k;
      for (var y = (hy - up).floor(); y < hy; y++) {
        final far = (hy - y) / up;
        // A ras de suelo se ven tumbadas, con una acequia entre una y otra.
        final band = (far * 4.4 + x / b.span * 3).floor();
        final tone = switch (band % 2) {
          0 => bloom ? .86 : .62,
          _ => .34,
        };
        put(x, y, (tone, tone * .46), ny: .02);
      }
    }
  }

  /// Muelle de ladrillo.
  void _quay() {
    for (var x = (b.span * .45).floor(); x < b.width; x++) {
      final top = floor(x.toDouble());
      for (var y = top.floor(); y < hy; y++) {
        final down = ((y - top) / k).floor();
        final joint = down % 2 == 1 || (x / k + down * 2).floor() % 5 == 0;
        put(
          x,
          y,
          down < 1
              ? (.78, .44)
              : joint
              ? (.3, .15)
              : (.42, .22),
        );
      }
    }
  }
}

import 'dart:math' as math;

import '../scene_params.dart';
import 'land_plan.dart';
import 'mountain_painter.dart';

/// Altiplano: volcanes con nieve, un salar que deslumbra, casas de adobe y cardones.
class PlateauPainter extends MountainPainter {
  PlateauPainter(super.b, super.noise);

  @override
  void paint() {
    range();
    cone(b.span * .33, 70 * k, 48 * k, (.48, .25), crater: 2);
    cone(b.span * .1, 74 * k, 66 * k, (.46, .24), crater: 3);
    _flat();
    _bank();
    cypress(b.span * .624, 17 * k);
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
    for (final (at, size) in const [
      (.488, 17.0),
      (.735, 20.0),
      (.755, 13.0),
      (.86, 16.0),
      (.99, 25.0),
    ]) {
      _cactus(at * b.span, size * k);
    }
    chapel(b.span * .895, 0);
  }

  /// El salar: una franja blanca y lisa, con sus grietas.
  void _flat() {
    for (var x = 0; x < b.span * .5; x++) {
      final up = (6 + noise.soft(x * .6 / k, 44) * 2) * k;
      for (var y = (hy - up).floor(); y < hy; y++) {
        final far = (hy - y) / up;
        final crack = noise.soft(x * 6 / k, y * 14 / k) > .68;
        put(x, y, crack ? (.6, .34) : (.76 - far * .06, .45), ny: .05);
      }
    }
  }

  void _bank() {
    for (var x = (b.span * .42).floor(); x < b.width; x++) {
      final top = floor(x.toDouble());
      for (var y = top.floor(); y < hy; y++) {
        final n = noise.at((x * 5 / k).round(), (y * 8 / k).round());
        // Ichu: matas de paja sobre la tierra.
        final tuft = noise.soft(x * 7 / k, y * 9 / k) > .62;
        final low = smoothstep(0, 1, (y - top) / (hy - top + 1)) * .12;
        final tone = (tuft ? .78 : .56 + (n > .6 ? .06 : 0)) - low;
        put(x, y, (tone, tone * .46), ny: .07);
      }
    }
  }

  /// Cardón, con los brazos hacia arriba.
  void _cactus(double x, double size) {
    final base = floor(x) + 2 * k, w = math.max(1.0, 2.6 * k);
    void stem(double at, double from, double to) {
      for (var i = 0.0; i < w; i++) {
        rect(at + i, from, 1, to - from, (.26, .11), nx: (i / w - .4) * .4);
      }
    }

    stem(x, base - size, base);
    for (final (side, low, high) in const [(-1, .42, .78), (1, .55, .92)]) {
      final arm = x + side * 4.4 * k;
      stem(arm, base - size * high, base - size * low);
      rect(
        math.min(x, arm),
        base - size * low - w * .5,
        4.4 * k + w,
        math.max(1, 2 * k),
        (.22, .1),
      );
    }
  }
}

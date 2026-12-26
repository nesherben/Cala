import 'dart:math' as math;

import '../relief_map.dart';
import '../scene_params.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// Bosque: lomas redondas cubiertas de abetos y cabañas de madera junto a un lago.
class ForestPainter extends LandBrush {
  ForestPainter(super.b, super.noise);

  void paint() {
    _ridge(36, 24, (.52, .28), 12, 3);
    _ridge(20, 22, (.37, .18), 88, 4);
    soil(Cover.grass, () => _ridge(8, 13, (.23, .1), 140, 5.5));
    soil(Cover.grass, _bank);
    // Detrás de las casas, más altos.
    for (final (i, at) in const [
      .47, .497, .6, .735, .757, .845, .875, .9, .925, .955, .985, //
    ].indexed) {
      pine(at * b.span, (18 + i * 7 % 11 + (at > .83 ? 8 : 0)) * k);
    }
    pine(b.span * .624, 17 * k);
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
  }

  /// Una loma con el borde de puntas de abeto. Las de lejos, más claras. Solo las dos
  /// primeras filas de árboles se distinguen: el cuerpo es liso y se aclara hacia el pie.
  void _ridge(double up, double swing, Shade tone, double seed, double wide) {
    for (var x = 0; x < b.width; x++) {
      final u = x / k;
      double row(double shift) {
        final at = u + shift, tooth = (at % wide) / wide * 2 - 1;
        final tree = (at / wide).floor();
        return (1 - tooth.abs()) *
            wide *
            (.8 + noise.at(tree * 7, seed.round()));
      }

      final hill = up + noise.soft(u * .9, seed) * swing;
      final near = up + noise.soft((u + 5) * .9, seed) * swing;
      final top = hy - (hill + row(0)) * k;
      // La segunda fila, más abajo y entre las de arriba.
      final second = hy - (hill - wide * 1.6 + row(wide / 2)) * k;
      final fall = ((hill - near) / 5).clamp(-.6, .6);
      for (var y = top.floor(); y < hy; y++) {
        final g = gully(x.toDouble(), y.toDouble(), seed: seed, wide: 1.4);
        final low = y < second
            ? .04
            : y < second + 2 * k
            ? -.06
            : .02 + math.max(0, fall) * .16 - g.cut * .16;
        final haze = smoothstep(.45, 1, (y - top) / (hy - top + 1)) * .07;
        put(
          x,
          y,
          (tone.$1 - low + haze, tone.$2 - low * .4 + haze * .4),
          nx: y < second ? 0 : fall * .16 + g.turn,
          ny: .03,
        );
      }
    }
  }

  void _bank() => swell((b.span * .43).floor(), floor, (.48, .24), 30);
}

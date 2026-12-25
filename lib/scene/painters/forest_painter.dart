import '../relief_map.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// Bosque: lomas redondas cubiertas de abetos y cabañas de madera junto a un lago.
class ForestPainter extends LandBrush {
  ForestPainter(super.b, super.noise);

  void paint() {
    _ridge(36, 24, (.5, .27), 12, 3);
    _ridge(20, 22, (.34, .17), 88, 4);
    soil(Cover.grass, () => _ridge(8, 13, (.24, .1), 140, 5.5));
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

  /// Una loma con el borde de puntas de abeto. Las de lejos, más claras.
  void _ridge(double up, double swing, Shade tone, double seed, double wide) {
    for (var x = 0; x < b.width; x++) {
      final u = x / k, tooth = (u % wide) / wide * 2 - 1;
      final tree = (u / wide).floor();
      final h =
          up +
          noise.soft(u * .9, seed) * swing +
          (1 - tooth.abs()) * wide * (.8 + noise.at(tree * 7, seed.round()));
      final top = hy - h * k;
      for (var y = top.floor(); y < hy; y++) {
        final layer = ((y - top) / k / wide + tree * .37) % 1;
        // Cada piso de ramas: claro arriba y, debajo, una franja de sombra.
        final shade = layer > .62 ? .1 : 0.0;
        put(
          x,
          y,
          (tone.$1 - shade, tone.$2 - shade * .4),
          nx: tooth * .1,
          ny: .03,
        );
      }
    }
  }

  void _bank() {
    for (var x = (b.span * .43).floor(); x < b.width; x++) {
      final top = floor(x.toDouble());
      for (var y = top.floor(); y < hy; y++) {
        final tone = turf(x, y, top, .45);
        put(x, y, (tone, tone * .48), ny: .08);
      }
    }
  }
}

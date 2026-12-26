import '../relief_map.dart';
import '../scene_params.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// Bosque: lomas redondas cubiertas de abetos y cabañas de madera junto a un lago.
class ForestPainter extends LandBrush {
  ForestPainter(super.b, super.noise);

  void paint() {
    // La lejana, lisa: con medias tintas quedaban puntos sueltos sobre el cielo.
    _ridge(36, 24, (.5, .27), 12, 5, mist: 0, shade: 0);
    _ridge(20, 22, (.36, .18), 88, 6);
    soil(Cover.grass, () => _ridge(7, 13, (.27, .1), 140, 8, mist: 0));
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

  /// Una loma con el borde de puntas de abeto: arriba, dos filas de árboles oscuras; debajo,
  /// el cuerpo liso se aclara con la bruma, y así la loma de delante se recorta contra él.
  void _ridge(
    double up,
    double swing,
    Shade tone,
    double seed,
    double wide, {
    double mist = .1,
    double shade = .06,
  }) {
    for (var x = 0; x < b.width; x++) {
      final u = x / k;
      double row(double shift) {
        final at = u + shift, tooth = (at % wide) / wide * 2 - 1;
        final tree = (at / wide).floor();
        return (1 - tooth.abs()) *
            wide *
            (.9 + noise.at(tree * 7, seed.round()));
      }

      final hill = up + noise.soft(u * .9, seed) * swing;
      final top = hy - (hill + row(0)) * k;
      // La segunda fila, más abajo y entre las de arriba.
      final second = hy - (hill - wide * 1.6 + row(wide / 2)) * k;
      for (var y = top.floor(); y < hy; y++) {
        // El filo de cada copa mira a la izquierda; el otro lado, en sombra.
        final right = (u + (y < second ? 0 : wide / 2)) % wide > wide / 2;
        final haze = smoothstep(wide * .8, wide * 3.2, (y - second) / k) * mist;
        final low = haze > .02
            ? 0.0
            : right
            ? shade
            : 0.0;
        put(x, y, (
          tone.$1 - low + haze,
          tone.$2 - low * .4 + haze * .4,
        ), ny: shade / 2);
      }
    }
  }

  void _bank() =>
      swell((b.span * .43).floor(), floor, (.5, .24), 30, folds: true);
}

import 'dart:math' as math;

import '../relief_map.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// Los farallones de la costa atlántica: centro, medio ancho y alto.
const atlanticStacks = [
  (.12, 15.0, 34.0),
  (.265, 29.0, 46.0),
  (.385, 8.0, 21.0),
];

/// Costa atlántica: farallones con un arco, acantilado de hierba y casas de piedra.
class AtlanticPainter extends LandBrush {
  AtlanticPainter(super.b, super.noise);

  void paint() {
    _farCoast();
    for (final (i, (at, half, up)) in atlanticStacks.indexed) {
      _stack(at * b.span, half * k, math.min(up * k, hy * .5), arch: i == 1);
    }
    _headland();
    cypress(b.span * .624, 17 * k);
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
    chapel(b.span * .755, 0);
    _granary(b.span * .865);
  }

  void _farCoast() {
    for (var x = 0; x < b.width; x++) {
      final h = (9 + noise.soft(x * .8 / k, 12) * 14) * k;
      for (var y = (hy - h).floor(); y < hy; y++) {
        final n = (noise.soft(x * 3 / k, y * 4 / k) - .5) * .12;
        put(x, y, (.56 + n, .29 + n * .6));
      }
    }
  }

  /// Peñasco de paredes rectas, con hierba en lo alto.
  void _stack(double cx, double half, double height, {bool arch = false}) {
    for (var x = (cx - half).floor(); x < cx + half; x++) {
      final t = (x - cx) / half;
      final h =
          height *
              math.pow(math.max(0, 1 - math.pow(t.abs(), 3.2)), .8) *
              (.9 + noise.soft(x * 3 / k, cx) * .2) -
          (t + 1) * height * .1;
      final top = hy - h;
      for (var y = top.floor(); y < hy; y++) {
        // El hueco del arco deja ver el horizonte.
        final gx = (x - cx - half * .34) / (half * .27);
        final gy = (hy - y) / (height * .56);
        if (arch && gx * gx + gy * gy < 1) continue;
        final a = noise.soft(x * 5 / k, y * 1.4 / k + cx);
        final c = noise.soft((x + 1.3 * k) * 5 / k, y * 1.4 / k + cx);
        final green = y - top < (2 + a * 3) * k;
        put(
          x,
          y,
          green ? (.5, .24) : (.38 + (a - .5) * .4, .2 + (a - .5) * .2),
          nx: (a - c) * 2.2 + t * .24,
          ny: green ? .1 : .02,
        );
      }
    }
  }

  void _headland() {
    for (var x = (b.span * .45).floor(); x < b.width; x++) {
      final top = floor(x.toDouble());
      final green = (hy - top) * (.5 + noise.soft(x * 2.4 / k, 150) * .25);
      for (var y = top.floor(); y < hy; y++) {
        final depth = y - top;
        if (depth < green) {
          // Prados cercados con muros de piedra.
          final fold = knolls(x.toDouble(), depth / k, 30);
          final u = x / k + depth / k * .8, wallHere = u % 23 < 1.1;
          b.cover = wallHere ? Cover.still : Cover.grass;
          put(
            x,
            y,
            wallHere
                ? (.74, .38)
                : (turf(x, y, top, .5) + fold, .24 + fold * .5),
            ny: .08,
          );
          b.cover = Cover.still;
          continue;
        }
        final a = noise.soft(x * 4 / k, y * 1.1 / k + 40);
        final c = noise.soft((x + 1.2 * k) * 4 / k, y * 1.1 / k + 40);
        final layer = noise.soft(x * .5 / k, y * 6 / k + 200);
        put(
          x,
          y,
          (.34 + (a - .5) * .3 + (layer - .5) * .2, .18 + (a - .5) * .16),
          nx: (a - c) * 2.2,
          ny: .03,
        );
      }
    }
  }

  /// Hórreo: granero de madera sobre pilares.
  void _granary(double x) {
    final base = floor(x) + 3 * k, w = 21 * k, top = base - 15 * k;
    for (final i in const [.06, .34, .62, .88]) {
      rect(x + w * i, base - 6 * k, 1.6 * k, 6 * k, (.7, .4), nx: -.16);
    }
    rect(x - k, base - 7 * k, w + 2 * k, 1.4 * k, (.74, .42), ny: .1);
    rect(x, top, w, 8 * k, (.42, .2), nx: -.14, ny: .03);
    // Tablas.
    for (var i = 2.0; i < 21; i += 2) {
      rect(x + i * k, top, 1, 8 * k, (.26, .12));
    }
    gable(x, top, w, 6 * k, (.24, .1), steep: .24, eaves: 2);
  }
}

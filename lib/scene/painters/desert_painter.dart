import 'dart:math' as math;

import '../scene_params.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// Desierto: dunas, un pueblo de adobe con su torre y palmeras junto al oasis.
class DesertPainter extends LandBrush {
  DesertPainter(super.b, super.noise);

  void paint() {
    _mesas();
    _dune(b.span * .06, 74 * k, 34 * k);
    _dune(b.span * .3, 80 * k, 50 * k);
    _sand();
    for (final (at, size) in const [(.49, 24.0), (.735, 25.0), (.97, 27.0)]) {
      palm(at * b.span, size * k);
    }
    palm(b.span * .624, 17 * k);
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
    _tower(b.span * .87);
  }

  /// Mesas de piedra a lo lejos, casi del color del cielo.
  void _mesas() {
    for (var x = 0; x < b.width; x++) {
      final n = noise.soft(x * .9 / k, 12);
      final h = (12 + smoothstep(.46, .54, n) * 14 + n * 4) * k;
      for (var y = (hy - h).floor(); y < hy; y++) {
        final layer = ((hy - y) / (3 * k)).floor().isEven ? .03 : 0.0;
        put(x, y, (.54 + layer, .27 + layer * .5));
      }
    }
  }

  /// Una duna: la cresta separa la cara al sol de la que está a la sombra.
  void _dune(double cx, double half, double height) {
    for (
      var x = math.max(0, (cx - half).floor());
      x < math.min(b.width, cx + half);
      x++
    ) {
      final t = (x - cx) / half;
      // Falda larga a un lado y corta al otro, con la cumbre afilada.
      final far = (t < .15 ? (.15 - t) / 1.15 : (t - .15) / .85).clamp(
        0.0,
        1.0,
      );
      final up = math.pow(1 - far, t < .15 ? 1.5 : 1.15) * height;
      for (var y = (hy - up).floor(); y < hy; y++) {
        final down = (y - (hy - up)) / height;
        // La cresta baja haciendo una curva.
        final ridge =
            cx + half * (.15 + math.sin(down * 3.6) * .13 - down * .1);
        final left = x < ridge;
        final wave = math.sin((y + math.sin(x * .09 / k) * 3 * k) * 1.1 / k);
        // Las ondas del viento, rayas sueltas sobre la cara lisa.
        final edge = y < hy - up + 1;
        final tone = edge
            ? .96
            : (left ? .76 : .55) - (wave > .86 && down > .25 ? .1 : 0);
        put(x, y, (tone, left ? .37 : .25), nx: left ? -.14 : .24, ny: .06);
      }
    }
  }

  /// La arena del pueblo, con ondas suaves.
  void _sand() {
    for (var x = (b.span * .42).floor(); x < b.width; x++) {
      final top = floor(x.toDouble()), near = floor(x + 2 * k) - top;
      for (var y = top.floor(); y < hy; y++) {
        final wave = math.sin((y + noise.soft(x * 2 / k, 30) * 12 * k) / k);
        final crest = y < top + 1, line = wave > .8 && y > top + 3 * k;
        final tone = crest ? .92 : (line ? .56 : .72);
        put(
          x,
          y,
          (tone, tone * .48),
          nx: (near / k).clamp(-.3, .3) * .5,
          ny: .08,
        );
      }
    }
  }

  /// La torre de adobe, más estrecha arriba y con almenas.
  void _tower(double x) {
    final base = floor(x) + 3 * k, up = math.min(40 * k, hy * .5);
    for (var j = 0.0; j < up; j++) {
      final half = (5.5 + j / up * 2.4) * k;
      for (var i = -half; i <= half; i++) {
        final edge = i.abs() > half - 1;
        put(
          x + i,
          base - up + j,
          edge ? (.22, .09) : (i > half * .4 ? (.5, .28) : (.62, .34)),
          nx: i > half * .4 ? .24 : -.17,
          ny: .03,
        );
      }
    }
    for (final i in const [-5.5, -1.5, 2.5]) {
      rect(x + i * k, base - up - 3 * k, 3 * k, 3 * k, (.62, .34), nx: -.17);
    }
    for (final (i, j) in const [(-3.0, 7.0), (1.0, 7.0), (-1.0, 17.0)]) {
      lampRect(
        x + i * k,
        base - up + j * k,
        2 * k,
        3.4 * k,
        .14,
        kindle(x + i, j),
      );
    }
    rect(x - 2 * k, base - 6 * k, 4 * k, 6 * k, (.16, .07));
  }
}

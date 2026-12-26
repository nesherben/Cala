import 'dart:math' as math;

import '../scene_params.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// Desierto: dunas, un pueblo de adobe con su torre y palmeras junto al oasis.
class DesertPainter extends LandBrush {
  DesertPainter(super.b, super.noise);

  void paint() {
    _mesas();
    _dune(b.span * .04, 84 * k, 36 * k);
    _dune(b.span * .27, 92 * k, 47 * k);
    _dune(b.span * .12, 70 * k, 17 * k);
    _dune(b.span * .38, 62 * k, 13 * k);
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

  /// Una duna: lomo largo y redondo a la luz, cresta en curva y caída corta en sombra.
  void _dune(double cx, double half, double height) {
    double up(double x) {
      final t = (x - cx) / half;
      final wave = (noise.soft(x * 1.7 / k, cx) - .5) * .2;
      if (t.abs() >= 1) return 0;
      final far = t < .2 ? (.2 - t) / 1.2 : (t - .2) / .8;
      // Sube cada vez más despacio y cae de golpe, sin llegar a pico.
      final body = t < .2
          ? .5 + .5 * math.cos(math.pow(far, .82) * math.pi)
          : math.pow(1 - far, 1.5).toDouble();
      return math.max(0, body + wave * far * (1 - far) * 4) * height;
    }

    final from = math.max(0, (cx - half).floor());
    for (var x = from; x < math.min(b.width, cx + half); x++) {
      final h = up(x.toDouble()), lean = (up(x + 3 * k) - h) / (3 * k);
      for (var y = (hy - h).floor(); y < hy; y++) {
        final down = (y - (hy - height)) / height;
        final deep = (y - (hy - h)) / k;
        // La cresta baja serpenteando.
        final ridge =
            cx + half * (.2 + math.sin(down * 4.6) * .15 - down * .24);
        final left = x < ridge;
        // Las ondas del viento siguen el lomo.
        final ripple =
            (deep + noise.soft(x * 2 / k, 30) * 5 + x * .06 / k) % 6 < 1;
        final low = smoothstep(.3, 1, down) * .06;
        final tone = deep * k < 1
            ? .95
            : left
            ? .78 - low - (ripple && deep > 5 ? .13 : 0)
            : .46 + low;
        put(
          x,
          y,
          (tone, left ? .38 - low : .2),
          nx: left ? -.1 - lean * .08 : .1,
          ny: .06,
        );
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
          edge ? (.22, .09) : (i > half * .3 ? (.44, .22) : (.7, .38)),
          nx: i > half * .3 ? .1 : -.12,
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

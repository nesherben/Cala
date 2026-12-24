import 'dart:math' as math;

import '../../domain/landscape.dart';
import '../relief_map.dart';
import '../scene_params.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// Arrozales: montes de piedra redondos entre la bruma y terrazas con agua.
class RicePainter extends LandBrush {
  RicePainter(super.b, super.noise);

  void paint() {
    for (final (at, half, up, tone) in const [
      (.44, 17.0, 40.0, .6),
      (.02, 22.0, 46.0, .6),
      (.7, 16.0, 44.0, .6),
      (.19, 24.0, 62.0, .46),
      (.32, 21.0, 44.0, .42),
      (.09, 19.0, 34.0, .4),
    ]) {
      _karst(at * b.span, half * k, math.min(up * k, hy * .6), tone);
    }
    _shore();
    soil(Cover.water, _terraces);
    for (final (at, size) in const [(.49, 14.0), (.735, 17.0), (.98, 21.0)]) {
      tree(at * b.span, size * k, b.land.season);
    }
    cypress(b.span * .624, 17 * k);
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
    _pagoda(b.span * .885);
  }

  /// Un monte empinado y de cima redonda. Cuanto más claro, más lejos.
  void _karst(double cx, double half, double height, double tone) {
    for (
      var x = math.max(0, (cx - half).floor());
      x < math.min(b.width, cx + half);
      x++
    ) {
      final t = (x - cx) / half;
      final h =
          math.pow(math.max(0, 1 - math.pow(t.abs(), 1.8)), .95) * height +
          (noise.soft(x * 5 / k, cx) - .5) * 5 * k;
      for (var y = (hy - h).floor(); y < hy; y++) {
        final n = noise.soft(x * 5 / k, y * 3 / k + cx);
        // La bruma se come el pie.
        final haze = smoothstep(.4, 1, (y - hy + h) / h) * .07;
        put(
          x,
          y,
          (tone + (n - .5) * .24 + haze, tone * .5 + (n - .5) * .1),
          nx: t * .3,
          ny: .04,
        );
      }
    }
  }

  /// Árboles en la otra orilla, al pie de los montes.
  void _shore() {
    for (var x = 0; x < b.span * .46; x++) {
      final tip = noise.at((x * 9 / k).round(), 14) * 3;
      final up = (4 + noise.soft(x * 3 / k, 260) * 7 + tip) * k;
      for (var y = (hy - up).floor(); y < hy; y++) {
        final n = noise.at((x * 7 / k).round(), (y * 9 / k).round());
        put(x, y, n > .6 ? (.3, .14) : (.18, .08), ny: .04);
      }
    }
  }

  /// Escalones de agua: un ribazo oscuro y una lámina que refleja el cielo.
  void _terraces() {
    final green = switch (b.land.season) {
      Season.autumn => .66,
      Season.winter => .4,
      _ => .46,
    };
    for (var x = (b.span * .42).floor(); x < b.width; x++) {
      final top = floor(x.toDouble());
      for (var y = top.floor(); y < hy; y++) {
        final bend = noise.soft(x * 1.2 / k, 80) * 9;
        final step = ((hy - y) / k + bend) % 5.5;
        final n = noise.at((x * 6 / k).round(), (y * 9 / k).round());
        put(
          x,
          y,
          step < 1.2
              ? (.2, .09)
              : step < 3.2
              ? (.82, .44)
              : (n > .55 ? green + .1 : green, green * .46),
          ny: .08,
        );
      }
    }
  }

  /// Pagoda de tres pisos, con los aleros vueltos hacia arriba.
  void _pagoda(double x) {
    var y = floor(x) + 3 * k;
    for (var i = 0; i < 3; i++) {
      final w = (13 - i * 2.6) * k, h = 7 * k;
      rect(x - w / 2 - 1, y - h, w + 2, h, (.14, .06));
      rect(x - w / 2, y - h, w, h, wall, nx: -.17, ny: .03);
      rect(x + w * .2, y - h, w * .3, h, (.7, .44), nx: .24, ny: .03);
      lampRect(x - 1.2 * k, y - 5 * k, 2.4 * k, 3.6 * k, .14, .3 + i * .15);
      _eaves(x, y - h, w * .5 + 5 * k);
      y -= h + 3 * k;
    }
    rect(x - .5, y - 5 * k, 1, 7 * k, (.18, .08));
  }

  void _eaves(double x, double y, double half) {
    for (var j = 0.0; j < 3.6 * k; j++) {
      final t = j / (3.6 * k), wide = half * (.45 + t * .55);
      for (var q = -wide; q <= wide; q++) {
        final curl = math.pow((q / wide).abs(), 4) * 2.2 * k * t;
        put(x + q, y - 3 * k + j - curl, (.2, .09), nx: q / wide * .16, ny: .1);
      }
    }
  }
}

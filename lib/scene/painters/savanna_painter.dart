import 'dart:math' as math;

import '../relief_map.dart';
import '../scene_params.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// Sabana: un volcán solitario al fondo, hierba dorada, acacias y chozas redondas.
class SavannaPainter extends LandBrush {
  SavannaPainter(super.b, super.noise);

  void paint() {
    _volcano(b.span * .27, 100 * k, 56 * k);
    soil(Cover.grass, _plain);
    umbrella(b.span * .06, 19, .62);
    umbrella(b.span * .37, 16, .5);
    umbrella(b.span * .49, 24, .7);
    umbrella(b.span * .745, 28, .8);
    cypress(b.span * .624, 17 * k);
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
    umbrella(b.span * .9, 44, 1.15);
  }

  void _volcano(double cx, double half, double height) {
    for (var x = 0; x < b.width; x++) {
      final t = ((x - cx) / half).abs().clamp(0.0, 1.0);
      // Cima llana y laderas largas.
      final h =
          math.min(math.pow(1 - t, 1.5) * height * 1.3, height) +
          noise.soft(x * 3 / k, 14) * 4 * k;
      for (var y = (hy - h).floor(); y < hy; y++) {
        final a = noise.soft(x * 4 / k, y * 1.4 / k);
        final snow = (hy - y) / height > .8 + (a - .5) * .5;
        final low = 1 - smoothstep(0, .75, (hy - y) / height);
        put(
          x,
          y,
          // Más oscuro bajo la nieve y con bruma al pie, para que no sea una mancha lisa.
          snow ? (.92, .56) : (.41 + low * .2 + (a - .5) * .1, .21 + low * .1),
          nx: (x - cx) / half * .3,
        );
      }
    }
  }

  /// Hierba alta y seca, a los dos lados del río.
  void _plain() {
    for (var x = 0; x < b.width; x++) {
      final left = (5 + noise.soft(x * .8 / k, 44) * 5) * k;
      final rise = math.max(
        hy - floor(x.toDouble()),
        left * (1 - smoothstep(.38, .44, x / b.span)),
      );
      final blade = noise.at((x * 9 / k).round(), 14) * 2.4 * k;
      for (var y = (hy - rise - blade).floor(); y < hy; y++) {
        final tone = turf(x, y, hy - rise - blade, .7);
        put(x, y, (tone, tone * .46), ny: .06);
      }
    }
  }
}

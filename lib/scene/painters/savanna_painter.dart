import 'dart:math' as math;

import '../relief_map.dart';
import '../scene_params.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// Sabana: un volcán solitario al fondo, hierba dorada, acacias y chozas redondas.
class SavannaPainter extends LandBrush {
  SavannaPainter(super.b, super.noise);

  void paint() {
    cone(
      b.span * .27,
      100 * k,
      58 * k,
      (.42, .22),
      blunt: 1.3,
      power: 1.5,
      crater: 4,
      snow: .78,
    );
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

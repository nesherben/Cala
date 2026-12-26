import 'dart:math' as math;

import '../relief_map.dart';
import '../scene_params.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// Selva: un tepuy con su cascada, copas apretadas y cabañas sobre pilotes en el río.
class JunglePainter extends LandBrush {
  JunglePainter(super.b, super.noise);

  void paint() {
    soil(Cover.grass, () => canopy(26, 15, (.54, .28), .05));
    _tableland();
    soil(Cover.grass, () => canopy(9, 11, (.3, .13), .12));
    soil(Cover.grass, _bank);
    for (final (at, size) in const [(.49, 24.0), (.745, 28.0)]) {
      palm(at * b.span, size * k);
    }
    palm(b.span * .624, 17 * k);
    umbrella(b.span * .9, 50, 1);
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
  }

  /// Copas redondas en fila: [up] es la altura y [wide], el ancho de cada una.
  void canopy(double up, double wide, Shade tone, double deep) {
    for (var x = 0; x < b.width; x++) {
      final u = x / k + noise.soft(x * .7 / k, up) * 14;
      final side = (u % wide) / wide * 2 - 1, tree = (u / wide).floor();
      final lift = noise.at(tree * 7, up.round()) * up * .5;
      final round = math.sqrt(math.max(0, 1 - side * side)) * wide * .5;
      final top = hy - (up + lift + round) * k;
      for (var y = top.floor(); y < hy; y++) {
        // Cada copa, clara arriba y oscura por debajo, sin medias tintas.
        final down = (y - top) / k;
        final low = down < wide * .3 ? 0.0 : (down < wide * .7 ? .6 : 1) * deep;
        put(
          x,
          y,
          (
            tone.$1 - low + (down < 1.5 ? .1 : 0),
            tone.$2 - low * .5 + (down < 1.5 ? .04 : 0),
          ),
          nx: side * .2 * (1 - smoothstep(wide * .3, wide, (y - top) / k)),
          ny: .1 - low * .5,
        );
      }
    }
  }

  /// Monte de cima llana y paredes de piedra.
  void _tableland() {
    final from = b.span * .04,
        to = b.span * .37,
        up = math.min(66 * k, hy * .6);
    for (var x = from.floor(); x < to; x++) {
      final edge = math.min(x - from, to - x) / k;
      final h =
          up * smoothstep(-2, 9, edge + (noise.soft(x * 5 / k, 21) - .5) * 5) -
          noise.soft(x * 2.4 / k, 60) * 5 * k;
      for (var y = (hy - h).floor(); y < hy; y++) {
        final down = (y - (hy - h)) / k;
        final a = noise.soft(x * 4.4 / k, y * .7 / k);
        final c = noise.soft((x + 1.4 * k) * 4.4 / k, y * .7 / k);
        // Arriba, selva; debajo, la pared con sus canales.
        final green = down < 5 + a * 4;
        final haze = smoothstep(up / k * .5, up / k, down) * .1;
        put(
          x,
          y,
          green
              ? (.24, .11)
              : (.44 + (a - .5) * .3 + haze, .24 + (a - .5) * .16),
          nx: (a - c) * 2 + (x - (from + to) / 2) / (to - from) * .16,
          ny: green ? .1 : 0,
        );
      }
    }
  }

  /// La orilla del pueblo, de maleza.
  void _bank() {
    for (var x = (b.span * .42).floor(); x < b.width; x++) {
      final top = floor(x.toDouble());
      final tuft = noise.at((x * 9 / k).round(), 14) * 3 * k;
      for (var y = (top - tuft).floor(); y < hy; y++) {
        final tone = turf(x, y, top - tuft, .27);
        put(x, y, (tone, tone * .48), ny: .06);
      }
    }
  }
}

/// Trópico: una isla verde y picuda, playa con palmeras y cabañas sobre el agua.
class TropicPainter extends JunglePainter {
  TropicPainter(super.b, super.noise);

  @override
  void paint() {
    _isle(b.span * .1, 60 * k, 30 * k);
    _isle(b.span * .29, 66 * k, 52 * k);
    _beach();
    for (final (at, size) in const [
      (.475, 26.0),
      (.505, 20.0),
      (.735, 30.0),
      (.76, 23.0),
      (.865, 34.0),
      (.93, 40.0),
      (.98, 30.0),
    ]) {
      palm(at * b.span, size * k);
    }
    palm(b.span * .624, 17 * k);
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
  }

  /// Isla de lomos afilados: barrancos en abanico, palmeral oscuro al pie y playa.
  void _isle(double cx, double half, double height) {
    final from = math.max(0, (cx - half).floor());
    for (var x = from; x < math.min(b.width, cx + half); x++) {
      final t = (x - cx) / half, u = x / k;
      final rough = noise.soft(u * 5, 33 + cx) - .5;
      final main = math.pow(math.max(0, 1 - t.abs()), 1.6);
      final arm = .52 * math.max(0, 1 - (t - .36).abs() * 3);
      final h = math.max(main, arm) * height * (1 + rough * .36) + 3 * k;
      final grove = (4 + noise.soft(u * 4, 70) * 7) * k * (1 - t.abs());
      for (var y = (hy - h).floor(); y < hy; y++) {
        final down = 1 - (hy - y) / height;
        final g = gully((x - cx) / (1 + down * 1.3), y.toDouble(), seed: cx);
        final sand = hy - y < 2 * k, trees = hy - y < grove;
        final shade = smoothstep(-.1, .16, t + g.cut * .3) * .08;
        put(
          x,
          y,
          sand
              ? (.88, .5)
              : trees
              ? (.22, .1)
              : (.45 - shade + g.cut * .4, .21 - shade * .4 + g.cut * .18),
          nx: trees ? 0 : t * .16 + g.turn * 2.2,
          ny: .06,
        );
      }
    }
  }

  /// Arena clara y, detrás, la maleza.
  void _beach() {
    for (var x = (b.span * .4).floor(); x < b.width; x++) {
      final top = floor(x.toDouble());
      final bush =
          noise.soft(x * 4 / k, 50) * 11 * k * smoothstep(.6, .8, x / b.span);
      final near = floor(x + 3 * k) - top;
      for (var y = (top - bush).floor(); y < hy; y++) {
        final n = noise.at((x * 6 / k).round(), (y * 8 / k).round());
        // La arena mojada, más oscura, y una raya de la última marea.
        final wet = hy - y < (3 + noise.soft(x * 2 / k, 77) * 3) * k;
        final tide =
            ((y - top) / k - 5 - noise.soft(x * 1.4 / k, 40) * 6).abs() < .5;
        put(
          x,
          y,
          y < top
              ? (n > .6 ? (.38, .18) : (.24, .11))
              : (wet ? .62 : (tide ? .7 : .88), wet ? .34 : .5),
          nx: y < top ? 0 : (near / k).clamp(-.3, .3) * .4,
          ny: .06,
        );
      }
    }
  }
}

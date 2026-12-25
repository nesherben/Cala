import 'dart:math' as math;

import '../../domain/landscape.dart';
import '../noise.dart';
import '../relief_map.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// El eje de las aspas del molino.
(double, double) millHub(ToneBuffer b, Noise noise) {
  final x = b.span * .895, k = b.unit;
  return (x, ground(b, noise, x) - 21 * k);
}

/// Altura de las lomas de la izquierda en la columna [x]: donde pastan las ovejas.
double pasture(ToneBuffer b, Noise noise, double x) =>
    b.horizon -
    (15 + math.sin(x / b.span * 9 + .4) * 5 + noise.soft(x / b.unit, 40) * 4) *
        b.unit;

/// Campo: lomas de cultivos, un pueblo con su iglesia y un molino sobre el río.
class CountryPainter extends LandBrush {
  CountryPainter(super.b, super.noise);

  void paint() {
    _hills();
    soil(Cover.grass, _fields);
    soil(Cover.grass, _bank);
    // Chopos junto al río.
    for (final (i, at) in const [.03, .07, .33, .37, .405].indexed) {
      final x = at * b.span, size = (17 + i * 5 % 9) * k;
      grow(x, size, .13, () => poplar(x, size));
    }
    for (final (at, size) in const [
      (.49, 15.0),
      (.735, 18.0),
      (.96, 18.0),
      (.995, 22.0),
    ]) {
      tree(at * b.span, size * k, b.land.season);
    }
    cypress(b.span * .624, 17 * k);
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
    chapel(b.span * .762, 0);
    mill();
    if (b.land.season == Season.summer || b.land.season == Season.autumn) {
      _bales();
    }
  }

  void _hills() {
    for (var x = 0; x < b.width; x++) {
      final h =
          (24 +
              math.sin(x / b.span * 6 + 1) * 8 +
              noise.soft(x * .8 / k, 12) * 16) *
          k;
      for (var y = (hy - h).floor(); y < hy; y++) {
        // La cresta marcada, para que se recorte contra el cielo, y la ladera cada vez más
        // clara hacia el pie, donde se junta la bruma. Sin ruido: solo la trama.
        final low = smoothstep(0, 26 * k, y - (hy - h));
        put(
          x,
          y,
          y < hy - h + 1 ? (.36, .2) : (.43 + low * .1, .22 + low * .1),
        );
      }
    }
  }

  /// Parcelas en las lomas, cada una con sus surcos.
  void _fields() {
    final ripe = b.land.season;
    for (var x = 0; x < b.width; x++) {
      final top = pasture(b, noise, x.toDouble());
      for (var y = top.floor(); y < hy; y++) {
        final depth = (y - top) / k;
        // Más anchas y tumbadas cuanto más cerca.
        final u = x / k + depth * 1.4;
        final plot = (u / 31).floor(), across = u % 31;
        final kind = (plot * 7 + (depth > 9 ? 3 : 0)) % 4;
        final hedge = across < 1.6 || (depth > 8.4 && depth < 9.8);
        final furrow = switch (kind) {
          0 => (depth * 1.0).floor().isEven,
          1 => ((u + depth) / 2.4).floor().isEven,
          _ => tuft(x, y),
        };
        final tone = switch ((ripe, kind)) {
          (Season.winter, 0 || 1) => furrow ? .34 : .24,
          (Season.summer, 0 || 1) => furrow ? .82 : .68,
          (Season.autumn, 0) => furrow ? .7 : .52,
          (Season.autumn, 1) => furrow ? .34 : .24,
          (Season.spring, 0) => furrow ? .66 : .42,
          _ => furrow ? .25 : .42,
        };
        put(x, y, hedge ? (.16, .07) : (tone, tone * .48), ny: .08);
      }
    }
  }

  /// La ladera del pueblo, de hierba.
  void _bank() {
    for (var x = (b.span * .42).floor(); x < b.width; x++) {
      final top = floor(x.toDouble()), near = floor(x + 2 * k) - top;
      for (var y = top.floor(); y < hy; y++) {
        final tone = turf(x, y, top, .42);
        put(
          x,
          y,
          (tone, tone * .5),
          nx: (near / k).clamp(-.3, .3) * .5,
          ny: .08,
        );
      }
    }
  }

  void poplar(double x, double size) {
    final base = pasture(b, noise, x) + 13 * k;
    if (b.land.season == Season.winter) {
      b.line(x, base - size, x, base, use((.1, .06), 0, 0));
      for (var j = .2; j < .9; j += .14) {
        final wide = (1 - j) * 3 * k;
        b.line(
          x - wide,
          base - size * (j + .12),
          x,
          base - size * j,
          use((.12, .07), 0, 0),
        );
        b.line(
          x + wide,
          base - size * (j + .12),
          x,
          base - size * j,
          use((.12, .07), 0, 0),
        );
      }
      return;
    }
    final light = b.land.season == Season.autumn ? (.66, .3) : (.3, .15);
    for (var y = 0.0; y < size; y++) {
      final half =
          math.sin(math.pow(y / size, .8) * math.pi * .9) * size * .13 + .4;
      for (var i = -half; i <= half; i++) {
        final n = noise.at(((x + i) * 7).round(), (y * 9).round());
        put(
          x + i,
          base - size + y,
          n > .5 ? light : (.15, .07),
          nx: i / half * .2,
        );
      }
    }
  }

  /// La torre del molino. Las aspas las pone el viento.
  void mill() {
    final (x, hub) = millHub(b, noise);
    final base = floor(x) + 3 * k;
    final top = hub + 1 * k;
    for (var y = top; y < base; y++) {
      final half = (5 + (y - top) / (base - top) * 2.6) * k;
      for (var i = -half; i <= half; i++) {
        put(x + i, y, wall, nx: i / half * .3, ny: .02);
      }
    }
    for (var j = 0.0; j < 8 * k; j++) {
      final half = j / (8 * k) * 6.4 * k;
      for (var i = -half; i <= half; i++) {
        put(x + i, top - 7 * k + j, (.25, .11), nx: i > 0 ? .2 : -.14, ny: .1);
      }
    }
    rect(x - 1.6 * k, base - 6 * k, 3.4 * k, 6 * k, (.14, .06));
    lampRect(x - k, hub + 8 * k, 2.4 * k, 3 * k, .14, .35);
  }

  /// Balas de paja en el prado.
  void _bales() {
    if (k < .6) return;
    for (final (at, down) in const [(.16, 7.0), (.24, 10.0), (.28, 6.0)]) {
      final x = at * b.span, y = pasture(b, noise, x) + down * k;
      for (var j = -2.6 * k; j <= 2.6 * k; j++) {
        for (var i = -3 * k; i <= 3 * k; i++) {
          final d = i * i / (9 * k * k) + j * j / (6.8 * k * k);
          if (d > 1) continue;
          put(
            x + i,
            y + j,
            d > .7 ? (.3, .14) : (.86, .42),
            nx: i / k * .05,
            ny: -j / k * .06,
          );
        }
      }
    }
  }
}

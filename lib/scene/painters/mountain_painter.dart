import 'dart:math' as math;

import '../../domain/landscape.dart';
import '../relief_map.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// Alto de la cumbre, en píxeles.
double peakHeight(ToneBuffer b) => math.min(
  const [74.0, 88.0, 104.0][b.land.height] * b.unit,
  b.horizon * .74,
);

/// Montaña: cumbres con nieve según la altitud, bosque, un prado con su pueblo y un lago.
class MountainPainter extends LandBrush {
  MountainPainter(super.b, super.noise);

  void paint() {
    range();
    final high = peakHeight(b);
    // Sin nieve: blanco detrás del pueblo parecía un tejado.
    peak(b.span * .74, 84 * k, high * .6, 41, snowy: false);
    peak(b.span * .3, 82 * k, high, 7);
    soil(Cover.grass, _forest);
    soil(Cover.grass, _meadow);
    for (final (at, size) in const [
      (.485, 17.0),
      (.51, 13.0),
      (.735, 20.0),
      (.755, 15.0),
      (.93, 25.0),
      (.955, 19.0),
      (.99, 28.0),
    ]) {
      pine(at * b.span, size * k);
    }
    cypress(b.span * .624, 17 * k);
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
    _church(b.span * .865);
  }

  /// La cordillera de atrás, casi del color del cielo. La nieve, solo por encima de una
  /// altura: bordeando la cresta parecía un halo.
  void range() {
    for (var x = 0; x < b.width; x++) {
      final n = noise.soft(x * 1.6 / k, 12), m = noise.soft(x * 5 / k, 190);
      final h = (16 + n * 34 + m * 7) * k;
      for (var y = (hy - h).floor(); y < hy; y++) {
        final snow = hy - y > (42 + m * 6) * k;
        final grain = (noise.soft(x * 3 / k, y * 4 / k) - .5) * .12;
        put(x, y, snow ? (.68 + grain, .4) : (.5 + grain, .27));
      }
    }
  }

  double _outline(double t, double seed) {
    if (t.abs() >= 1) return 0;
    // Ni recta ni simétrica: con hombros y una pared más empinada.
    final lean = t < 0 ? t * 1.04 : t * .96;
    final main =
        math.pow(math.max(0, 1 - lean.abs()), t < 0 ? 1.45 : 1.2).toDouble() +
        (noise.soft(t * 13 + seed, 61 + seed) - .5) *
            .26 *
            smoothstep(0, .3, t.abs());
    final arm = .66 * math.max(0, 1 - (t - .34).abs() * 2.4);
    final rough = (noise.soft(t * 44 + seed, 33 + seed) - .5) * .24;
    return math.max(0, math.max(main, arm) + rough * (1 - t.abs()));
  }

  void peak(
    double cx,
    double half,
    double height,
    double seed, {
    bool snowy = true,
  }) {
    // Con más altitud, la nieve baja más.
    final line =
        const [.2, .36, .52][b.land.height] +
        (b.land.season == Season.winter ? .14 : 0);
    for (
      var x = math.max(0, (cx - half).floor());
      x < math.min(b.width, cx + half);
      x++
    ) {
      final h = _outline((x - cx) / half, seed) * height;
      if (h <= 0) continue;
      final next = _outline((x + 2 * k - cx) / half, seed) * height;
      final top = hy - h, slope = ((h - next) / (2 * k)).clamp(-1.6, 1.6);
      final bulge = (x - cx) / half;
      for (var y = top.floor(); y < hy; y++) {
        final up = (hy - y) / height, down = (y - top) / height;
        final spread = (x - cx) / (1 + down * 1.2);
        final a = noise.soft(spread * 3.4 / k + 90 + seed, y * .9 / k);
        final c = noise.soft(
          (spread + 1.4 * k) * 3.4 / k + 90 + seed,
          y * .9 / k,
        );
        final (fx, fy) = facets(spread + seed, y.toDouble());
        final white = snowy && up > 1 - line + (a - .5) * .5;
        final cave = (a - .5) * (white ? .16 : .36);
        final haze = smoothstep(.55, 1.1, down) * .1;
        put(
          x,
          y,
          white
              ? (.84 + cave, .56 + cave * .6)
              : (.42 + cave + haze, .23 + cave * .6 + haze * .6),
          nx:
              slope * .14 +
              bulge * .2 +
              (a - c) * (white ? 1.6 : 2.4) +
              fx * (white ? .5 : 1),
          ny: .1 + fy * .4 - down * .1,
        );
      }
    }
  }

  /// Abetos al pie de los montes, como una trama de puntas.
  void _forest() {
    for (var x = 0; x < b.width; x++) {
      final t = x / b.span;
      final band =
          (7 + noise.soft(x * 1.4 / k, 260) * 15) *
          k *
          (1 - smoothstep(.4, .55, t) * .3);
      final tooth = (x / k % 4.2) / 4.2,
          tip = (1 - (tooth * 2 - 1).abs()) * 5 * k;
      for (var y = (hy - band - tip).floor(); y < hy; y++) {
        final n = noise.at((x * 7 / k).round(), (y * 9 / k).round());
        put(
          x,
          y,
          n > .62 ? (.24, .12) : (.13, .06),
          nx: (tooth - .5) * .14,
          ny: .03,
        );
      }
    }
  }

  /// El prado, con alguna mata suelta.
  void _meadow() {
    final base = switch (b.land.season) {
      Season.spring => .5,
      Season.summer => .44,
      Season.autumn => .56,
      Season.winter => .38,
    };
    for (var x = (b.span * .45).floor(); x < b.width; x++) {
      final top = floor(x.toDouble());
      final near = floor(x + 2 * k) - top;
      for (var y = top.floor(); y < hy; y++) {
        final tone = turf(x, y, top, base);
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

  /// Ermita de aguja fina.
  void _church(double x) {
    final base = floor(x) + 3 * k, w = 15 * k, h = 9 * k, up = 22 * k;
    rect(x - 1, base - h, w + 2, h, (.2, .07));
    rect(x, base - h, w, h, wall, nx: -.17, ny: .03);
    gable(x, base - h, w, 6 * k, (.2, .09), steep: .26);
    window(x + 9 * k, base - 7 * k);
    final tx = x - 5 * k;
    rect(tx - 1, base - up, 7 * k + 2, up, (.2, .07));
    rect(tx, base - up, 7 * k, up, wall, nx: -.17);
    rect(tx + 4.8 * k, base - up, 2.2 * k, up, (.76, .48), nx: .24);
    lampRect(tx + 2 * k, base - up + 3 * k, 2.4 * k, 4 * k, .14, .4);
    for (var j = 0.0; j < 14 * k; j++) {
      final wide = j / (14 * k) * 4.4 * k;
      for (var i = -wide; i <= wide; i++) {
        put(tx + 3.5 * k + i, base - up - 14 * k + j, (
          .2,
          .09,
        ), nx: i > 0 ? .2 : -.13);
      }
    }
    rect(tx + 2 * k, base - 5 * k, 3 * k, 5 * k, (.14, .06));
  }
}

/// Norte: paredes de fiordo con nieve, casas de madera pintada y su iglesia de tablas.
class NorthPainter extends MountainPainter {
  NorthPainter(super.b, super.noise);

  @override
  void paint() {
    range();
    final high = peakHeight(b);
    // Dos paredes que caen al agua y dejan el fiordo en medio.
    peak(b.span * .99, 84 * k, high * .72, 23);
    peak(b.span * .33, 52 * k, high * .6, 57);
    peak(b.span * .08, 72 * k, high * .95, 7);
    _rock();
    for (final (at, size) in const [
      (.49, 15.0),
      (.735, 19.0),
      (.75, 14.0),
      (.96, 22.0),
      (.99, 17.0),
    ]) {
      pine(at * b.span, size * k);
    }
    pine(b.span * .624, 17 * k);
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
    _stave(b.span * .875);
  }

  /// La orilla: roca abajo y hierba, o nieve en invierno, arriba.
  void _rock() {
    final white = b.land.season == Season.winter;
    for (var x = (b.span * .45).floor(); x < b.width; x++) {
      final top = floor(x.toDouble());
      for (var y = top.floor(); y < hy; y++) {
        final (fx, fy) = facets(x.toDouble(), y.toDouble());
        final n = noise.soft(x * 4 / k, y * 6 / k + 60);
        final cover = y - top < (4 + n * 6) * k;
        put(
          x,
          y,
          !cover
              ? (.36 + (n - .5) * .3, .19)
              : white
              ? (.88, .56)
              : (.44 + (n - .5) * .2, .2),
          nx: cover ? 0 : fx * 1.6,
          ny: cover ? .1 : fy,
        );
      }
    }
  }

  /// Iglesia de tablas: tejados empinados, uno encima de otro, y una aguja.
  void _stave(double x) {
    final base = floor(x) + 3 * k;
    const wood = (.3, .15), roof = (.17, .07);
    var y = base;
    for (final (w, h, rh) in const [
      (22.0, 7.0, 7.0),
      (14.0, 4.0, 7.0),
      (7.0, 4.0, 9.0),
    ]) {
      final left = x - w * k / 2;
      rect(left, y - h * k, w * k, h * k, wood, nx: -.14, ny: .03);
      rect(left + w * k * .7, y - h * k, w * k * .3, h * k, (.24, .12), nx: .2);
      gable(left, y - h * k, w * k, rh * k, roof, steep: .4, eaves: 1.8);
      y -= (h + rh - 1.5) * k;
    }
    rect(x - .5, y - 6 * k, 1, 7 * k, roof);
    lampRect(x - 1.2 * k, base - 5 * k, 2.6 * k, 5 * k, .1, .35);
    for (final i in const [-7.0, 5.0]) {
      lampRect(x + i * k, base - 5 * k, 2 * k, 2.6 * k, .12, kindle(x + i, 3));
    }
  }
}

/// Hielo: un iceberg, la costa blanca y unas pocas casas con su antena.
class IcePainter extends MountainPainter {
  IcePainter(super.b, super.noise);

  @override
  void paint() {
    _shelf();
    _berg(b.span * .21, 52 * k, math.min(54 * k, hy * .5));
    _berg(b.span * .4, 17 * k, 14 * k);
    _snow();
    pine(b.span * .624, 17 * k);
    final roomy = k >= .6;
    for (final (h, always) in housesOf(b.land)) {
      if (roomy || always) house(h);
    }
    _mast(b.span * .9);
  }

  /// La banquisa, a lo lejos.
  void _shelf() {
    for (var x = 0; x < b.width; x++) {
      final n = noise.soft(x * 1.4 / k, 12);
      final h = (9 + n * 12 + smoothstep(.5, .54, n) * 5) * k;
      for (var y = (hy - h).floor(); y < hy; y++) {
        final crack = noise.soft(x * 7 / k, y * .8 / k) > .66;
        put(x, y, crack ? (.62, .32) : (.74, .4));
      }
    }
  }

  /// Perfil de un iceberg: picos, hombros y un corte a plomo.
  static const _crags = [
    (-1.0, 0.0),
    (-.93, .2),
    (-.7, .3),
    (-.56, .62),
    (-.36, 1.0),
    (-.22, .9),
    (-.06, .56),
    (.14, .5),
    (.3, .7),
    (.44, .6),
    (.6, .3),
    (.9, .24),
    (1.0, 0.0),
  ];

  /// Bloque tallado: cada tramo del perfil es una cara, clara u oscura según a dónde mire,
  /// con el canto marcado y el pie comido por el agua.
  void _berg(double cx, double half, double height) {
    (double, int) at(double t) {
      for (var i = 1; i < _crags.length; i++) {
        final (a, ha) = _crags[i - 1];
        final (c, hc) = _crags[i];
        if (t <= c) return (ha + (hc - ha) * (t - a) / (c - a), i);
      }
      return (0, _crags.length - 1);
    }

    for (var x = (cx - half).floor(); x < cx + half; x++) {
      final t = ((x - cx) / half).clamp(-1.0, 1.0), h = at(t).$1 * height;
      if (h < 1) continue;
      for (var y = (hy - h).floor(); y < hy; y++) {
        final down = (y - hy + h) / height;
        // Las aristas bajan torcidas, cada vez más abiertas.
        final bend =
            down * .22 + (noise.soft(y * 2.6 / k, cx) - .5) * .22 * down;
        final face = at((t / (1 + down * .3) - bend).clamp(-1.0, 1.0)).$2;
        final rise = _crags[face].$2 - _crags[face - 1].$2;
        final lit = rise > .02;
        final crack =
            noise.soft((x + y) * 3 / k, (y - x * .3) * 8 / k) > .74 && !lit;
        final edge = y < hy - h + 1, foot = hy - y < 2 * k;
        final tone = foot
            ? .4
            : edge
            ? 1.0
            : lit
            ? .95 - down * .06
            : (rise < -.25 ? .56 : .7) - down * .06 - (crack ? .14 : 0);
        put(x, y, (tone, tone * .58), nx: lit ? -.1 : .1, ny: .05);
      }
    }
  }

  /// La costa: ventisqueros en capas y, al llegar al mar, el corte del hielo.
  void _snow() {
    for (var x = (b.span * .43).floor(); x < b.width; x++) {
      final top = floor(x.toDouble()), near = floor(x + 3 * k) - top;
      final cliff = (4 + noise.soft(x * 3 / k, 90) * 4) * k;
      for (var y = top.floor(); y < hy; y++) {
        final down = (y - top) / k;
        final drift = (down + noise.soft(x * 1.2 / k, 60) * 14) % 9;
        final wall = hy - y < cliff;
        final g = gully(x.toDouble(), y.toDouble(), wide: 6, long: .4);
        final low = drift < 3 && down > 2 ? .22 - drift * .05 : 0.0;
        put(
          x,
          y,
          wall
              ? (.54 + g.cut * .5, .28 + g.cut * .2)
              : (.94 - low, .56 - low * .6),
          nx: wall ? g.turn * 1.6 : (near / k).clamp(-.3, .3) * .4,
          ny: .08,
        );
      }
    }
  }

  /// Antena con su luz.
  void _mast(double x) {
    final base = floor(x) + 2 * k, up = math.min(46 * k, hy * .56);
    const iron = (.2, .12);
    b.line(x - 4 * k, base, x, base - up, use(iron, 0, 0));
    b.line(x + 4 * k, base, x, base - up, use(iron, 0, 0));
    for (var j = .12; j < .9; j += .13) {
      final half = 4 * k * (1 - j);
      rect(x - half, base - up * j, half * 2, 1, iron);
    }
    lampRect(x - 1.2 * k, base - up - 2 * k, 2.4 * k, 2.4 * k, .4, .1);
  }
}

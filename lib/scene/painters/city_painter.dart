import 'dart:math' as math;

import '../../domain/landscape.dart';
import '../noise.dart';
import 'land_brush.dart';
import 'land_plan.dart';

/// Ciudad: un perfil lejano, los edificios del centro, las casas del muelle y, según lo
/// que haya, un puente sobre el río o las grúas del puerto.
class CityPainter extends LandBrush {
  CityPainter(super.b, super.noise);

  Landscape get _land => b.land;

  /// Sitio que queda por encima del horizonte, en unidades.
  double get _room => hy / k;

  void paint() {
    _far();
    _land.coast ? _port() : _bridge();
    _towers();
    _quay();
    _landmark();
    final roomy = k >= .6;
    for (final (h, always) in housesOf(_land)) {
      if (roomy || always) house(h);
    }
    for (final (at, size) in const [(.648, 19.0), (.49, 13.0), (.995, 11.0)]) {
      if (at == .648) {
        cypress(at * b.span, size * k);
      } else {
        tree(at * b.span, size * k, _land.season);
      }
    }
  }

  /// Lo más lejano, casi del color del cielo.
  void _far() {
    final r = SceneRandom(313);
    final tall = 9.0 + _land.size * 5;
    for (var x = -4 * k; x < b.width;) {
      final w = r.range(5, 13) * k, lift = r.next();
      final middle = 1 - (x / b.width - .3).abs();
      final h = math.min(_room * .5, 5 + lift * lift * tall + middle * 4) * k;
      final tone = .5 + r.range(-.05, .05);
      rect(x, hy - h, w, h, (tone, .25));
      if (w > 4) {
        for (var q = 0; q < 3; q++) {
          lampRect(
            x + 1 + r.next() * (w - 2),
            hy - h + 2 + r.next() * (h - 3).clamp(0, 99),
            1,
            1,
            tone,
            r.range(.2, 1.3),
            on: .7,
          );
        }
      }
      x += w + (r.next() < .2 ? 2 * k : 0);
    }
  }

  /// El centro: más alto y apretado cuanta más gente.
  void _towers() {
    final r = SceneRandom(2718);
    final small = k < .75;
    // De noche, en los más pequeños, oscuras: con el tono del cielo solo quedaban las ventanas.
    final dim = k < .6 ? .4 : 1.0;
    final peak = const [30.0, 44.0, 66.0, 88.0][_land.size];
    for (final deep in const [true, false]) {
      for (var at = deep ? .44 : .5; at < 1.0;) {
        // Ahí, además, menos y más anchos: finos serían rayas.
        final w = r.range(deep ? 9 : 11, deep ? 14 : 17) * (small ? 1.6 : 1);
        final lift = r.next();
        // El corazón, a media altura del lado derecho.
        final heart = 1 - ((at - .7).abs() * 2.6).clamp(0.0, 1.0);
        final h = math.min(
          // En los formatos pequeños, que no tapen el sol ni la luna.
          _room * (small ? .5 : .74),
          (deep ? 1.0 : .62) * peak * (.42 + heart * .4 + lift * .3),
        );
        final x = at * b.span;
        final light = deep ? .5 : .72 + r.range(-.04, .04);
        final fw = prism(
          x,
          hy.toDouble(),
          w * k,
          h * k,
          (light, (deep ? .24 : .3) * dim),
          (deep ? .34 : .5, (deep ? .17 : .2) * dim),
        );
        // Pocas ventanas y poco marcadas: que se lea la silueta y no una rejilla.
        panes(
          x,
          hy - h * k,
          fw,
          h * k,
          row: deep ? 9 : 7,
          column: 5,
          glass: deep ? .34 : .4,
          busy: .55,
        );
        _roof(x, hy - h * k, w * k, r.next());
        at += (w + r.range(-1, 4)) * k / b.span;
      }
    }
  }

  void _roof(double x, double y, double w, double which) {
    const iron = (.2, .1);
    if (which < .3) {
      // Un cuerpo más estrecho encima.
      rect(x + w * .2, y - 4 * k, w * .6, 4 * k, (.6, .27), nx: -.12);
    } else if (which < .5) {
      rect(x + w * .5, y - 9 * k, 1, 9 * k, iron);
    } else if (which < .7 && _land.style == LandStyle.america) {
      // Depósito de agua.
      rect(x + w * .3, y - 5 * k, 4 * k, 3.6 * k, (.3, .14), nx: -.1);
      rect(x + w * .3 + k, y - 6.4 * k, 2 * k, 1.4 * k, iron);
      rect(x + w * .3, y - 1.6 * k, 1, 2 * k, iron);
      rect(x + w * .3 + 3 * k, y - 1.6 * k, 1, 2 * k, iron);
    }
  }

  /// El muelle de piedra.
  void _quay() {
    for (var x = (b.span * .45).floor(); x < b.width; x++) {
      final top = floor(x.toDouble());
      for (var y = top.floor(); y < hy; y++) {
        final down = ((y - top) / k).floor();
        final joint = down % 3 == 2 || (x / k + down ~/ 3 * 4).floor() % 8 == 0;
        put(
          x,
          y,
          down < 1
              ? (.7, .4)
              : joint
              ? (.3, .15)
              : (.44, .24),
        );
      }
    }
    // Farolas.
    for (final at in const [.475, .565, .69, .775]) {
      final x = at * b.span, y = floor(x) - 9 * k;
      rect(x, y, 1, 9 * k, (.1, .06));
      lampRect(x - k * .6, y - 1.4 * k, 2 * k, 1.8 * k, .8, .25);
    }
  }

  void _bridge() {
    final end = b.span * .47, deck = hy - 9 * k, stone = (.58, .33);
    if (_land.style == LandStyle.america || _land.size == 3) {
      // Colgante.
      for (final at in const [.12, .35]) {
        final x = at * b.span;
        rect(x - 1.4 * k, hy - 34 * k, 2.8 * k, 34 * k, (.34, .18), nx: -.1);
        rect(x - 2.4 * k, hy - 34 * k, 4.8 * k, 1.6 * k, (.34, .18), ny: .1);
        lampRect(x - .5, hy - 36 * k, 1.4, 1.4, .3, .3);
      }
      for (var x = 0.0; x < end; x++) {
        final t = x / b.span;
        final u = t < .12
            ? (.12 - t) / .115
            : t < .35
            ? (1 - ((t - .235) / .115).abs()) * .98
            : (t - .35) / .115;
        final cable =
            hy - 33 * k + (23 * u.clamp(0, 1) * (2 - u.clamp(0, 1))) * k;
        put(x, cable, (.24, .16));
        if (x.floor() % math.max(3, (5 * k).round()) == 0) {
          rect(x, cable, 1, math.max(1, deck - cable), (.4, .2));
        }
      }
    } else {
      // De piedra, por arcos.
      final wide = 25 * k, rise = 7.5 * k;
      for (var x = 0.0; x < end; x++) {
        final u = ((x + 6 * k) % wide) / wide * 2 - 1;
        final hollow = u.abs() < .82
            ? math.sqrt(1 - math.pow(u / .82, 2)) * rise
            : 0;
        for (var y = deck; y < hy - hollow; y++) {
          put(
            x,
            y,
            hollow > 0 && y > hy - hollow - 1.5 * k ? (.4, .2) : stone,
            nx: u * .1,
          );
        }
      }
    }
    rect(0, deck - k, end, 1.8 * k, (.68, .38), ny: .1);
    rect(0, deck + k, end, 1, (.2, .1));
    for (var x = 9 * k; x < end; x += 21 * k) {
      rect(x, deck - 8 * k, 1, 7 * k, (.12, .08));
      lampRect(x - k * .6, deck - 9.4 * k, 2 * k, 1.8 * k, .8, .25);
    }
  }

  /// El puerto: un espigón con contenedores y dos grúas.
  void _port() {
    const iron = (.24, .14);
    rect(0, hy - 3 * k, b.span * .27, 3 * k, (.44, .22), ny: .05);
    final r = SceneRandom(77);
    for (var x = 2 * k; x < b.span * .24; x += 7 * k) {
      for (var j = 0; j < 1 + r.next() * 2.6; j++) {
        rect(x, hy - (6 + j * 3) * k, 6.4 * k, 2.8 * k, (
          r.range(.3, .8),
          r.range(.16, .36),
        ), nx: -.1);
      }
    }
    for (final (at, up) in const [(.07, 34.0), (.19, 28.0)]) {
      final x = at * b.span, h = math.min(up, _room * .55) * k, y = hy - h;
      rect(x, y, 1.5 * k, h, iron);
      rect(x + 7 * k, y, 1.5 * k, h, iron);
      b.line(x, hy - 3 * k, x + 7 * k, y + h * .4, use(iron, 0, 0));
      b.line(x + 7 * k, hy - 3 * k, x, y + h * .4, use(iron, 0, 0));
      rect(x - 13 * k, y, 27 * k, 1.8 * k, iron, ny: .1);
      b.line(x + 4 * k, y - 7 * k, x - 12 * k, y, use(iron, 0, 0));
      b.line(x + 4 * k, y - 7 * k, x + 13 * k, y, use(iron, 0, 0));
      rect(x + 3.4 * k, y - 7 * k, 1.4 * k, 7 * k, iron);
      rect(x - 9 * k, y, 1, h * .34, (.3, .18));
      lampRect(x + 3.4 * k, y - 8.5 * k, 1.5, 1.5, .3, .3);
    }
  }

  /// El edificio que manda, donde en la cala está el faro.
  void _landmark() {
    final x = b.span * .885, base = floor(x) + k;
    double tall(double wanted) => math.min(wanted, _room * .72) * k;
    const pale = (.92, .52), side = (.5, .27), dark = (.24, .1);
    switch (_land.style) {
      case LandStyle.south:
        // Catedral con cúpula y campanario.
        final h = tall(24), w = 30 * k, up = tall(56);
        // La cúpula, antes que la pared que la sostiene.
        dome(x + 13 * k, base - h - 4 * k, 8 * k, 11 * k, (.3, .13), .22);
        prism(x - 4 * k, base, w, h, pale, side);
        gable(x - 4 * k, base - h, w, 4 * k, dark);
        prism(x + 5 * k, base - h, 16 * k, 4 * k, pale, side);
        rect(x + 13 * k, base - h - 20 * k, 1, 6 * k, dark);
        _spire(x - 8 * k, base, 8 * k, up, pale, side, 9 * k);
        // Rosetón y puerta, centrados en la fachada.
        final mid = x - 4 * k + w * .32;
        disc(mid, base - h + 7 * k, 2.6 * k, 2.6 * k, (.14, .06));
        lampRect(mid - k, base - h + 6 * k, 2 * k, 2 * k, .4, .3);
        _arch(mid - 2.5 * k, base, 5 * k, 9 * k);
      case LandStyle.north:
        // Torre del reloj.
        final up = tall(58), h = tall(20);
        final fw = prism(x, base, 28 * k, h, pale, side, rim: false);
        panes(x, base - h, fw, h, column: 5);
        gable(x, base - h, 28 * k, 9 * k, dark);
        _spire(x - 9 * k, base, 11 * k, up, pale, side, 17 * k);
        // La esfera, centrada en la cara clara y con su aro.
        final cx = (x - 5.5 * k).roundToDouble();
        final cy = (base - up + 7 * k).roundToDouble();
        disc(cx, cy, 3.2 * k, 3.2 * k, dark);
        b.surface = (dark: .5, nx: 0, ny: 0, lamp: .2, lit: 1);
        b.disc(cx, cy, 2.3 * k, 2.3 * k, .97);
        rect(cx, cy - 1.6 * k, 1, 2 * k, dark);
        rect(cx, cy, 1.6 * k, 1, dark);
      case LandStyle.east:
        // Gran cúpula entre dos torres finas.
        final h = tall(18), w = 30 * k, up = tall(54);
        for (final i in const [-9.0, 22.0]) {
          prism(x + i * k, base, 3.4 * k, up, pale, side, rim: false);
          rect(x + (i - 1) * k, base - up * .8, 5.4 * k, 1.6 * k, side, ny: .1);
          dome(x + (i + 1.7) * k, base - up, 2.2 * k, 5 * k, (.42, .2), .3);
        }
        dome(x + 8 * k, base - h, 11 * k, 14 * k, (.34, .15), .22);
        prism(x - 7 * k, base, w, h, pale, side, part: .7);
        rect(x + 8 * k, base - h - 19 * k, 1, 6 * k, dark);
        for (final i in const [-4.0, 5.0, 14.0]) {
          _arch(x + i * k, base, 4.6 * k, 8 * k);
        }
      case LandStyle.asia:
        // Pagoda: cada tejado, más corto que el de abajo y con los picos levantados.
        final up = tall(50), floors = up / k > 34 ? 5 : 3, step = up / floors;
        final cx = x + 3 * k;
        for (var i = 0; i < floors; i++) {
          final half = (13 - i * 1.7) * k, y = base - i * step;
          rect(cx - half * .62, y - step, half * 1.24, step, pale, nx: -.12);
          rect(cx + half * .3, y - step, half * .32, step, side, nx: .24);
          lampRect(
            cx - half * .3,
            y - step * .62,
            half * .24,
            step * .34,
            .16,
            .2,
          );
          lampRect(
            cx + half * .06,
            y - step * .62,
            half * .24,
            step * .34,
            .16,
            .35,
          );
          for (var j = 0.0; j < step * .36; j++) {
            final t = j / (step * .36);
            final wide = half * (.55 + t * t * .55);
            for (var q = -wide; q <= wide; q++) {
              final curl = math.pow((q / wide).abs(), 4) * 2.4 * k;
              put(
                cx + q,
                y - step - step * .1 + j - curl,
                (.24, .1),
                nx: q / wide * .16,
                ny: .12 - t * .1,
              );
            }
          }
        }
        rect(cx, base - up - 11 * k, 1.2, 9 * k, dark);
      case LandStyle.america:
        // Rascacielos escalonado con aguja: el cuerpo más ancho, delante.
        final up = tall(74);
        for (final (w, part) in const [(12.0, .94), (19.0, .78), (26.0, .52)]) {
          final left = x + (4 - w / 2) * k;
          final fw = prism(left, base, w * k, up * part, (.8, .4), (.5, .24));
          panes(left, base - up * part, fw, up * part, column: 4, busy: .8);
        }
        rect(
          x + 3.4 * k,
          base - up * 1.0 - 9 * k,
          1.4 * k,
          up * .06 + 9 * k,
          dark,
        );
    }
  }

  /// Torre cuadrada con campanas y tejado en punta de alto [tip].
  void _spire(
    double x,
    double base,
    double w,
    double h,
    Shade front,
    Shade side,
    double tip,
  ) {
    final y = base - h;
    prism(x, base, w, h, front, side, rim: false);
    if (b.land.style == LandStyle.south) {
      _arch(x + k, y + 9 * k, 3 * k, 6 * k);
      rect(x - .5, y + 11 * k, w + 1, 1, (.5, .28));
    }
    for (var j = 0.0; j < tip; j++) {
      final half = (j / tip) * (w / 2 + k);
      for (var i = -half; i <= half; i++) {
        put(
          x + w / 2 + i,
          y - tip + j,
          (.26, .11),
          nx: i > 0 ? .2 : -.13,
          ny: .06,
        );
      }
    }
  }

  void _arch(double x, double base, double w, double h) {
    disc(x + w / 2, base - h + w / 2, w / 2, w / 2, (.14, .06));
    rect(x, base - h + w / 2, w, h - w / 2, (.14, .06));
  }
}

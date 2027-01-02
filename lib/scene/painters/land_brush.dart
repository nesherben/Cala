import 'dart:math' as math;

import '../../domain/landscape.dart';
import '../noise.dart';
import '../relief_map.dart';
import '../scene_params.dart';
import 'land_plan.dart';

/// Tono de día y de noche.
typedef Shade = (double, double);

/// Pared encalada, y la misma por el costado en sombra.
const wall = (.96, .56), wallSide = (.76, .3);

/// Sitio de una casa: esquina, ancho, alto y suelo.
typedef Plot = (double, double, double, double, double);

/// De qué es la muralla de una ciudadela, con el tono del muro y el del torreón.
enum _Wall {
  stone((.7, .36), (.88, .46)),
  blocks((.66, .34), (.84, .44)),
  mud((.62, .32), (.84, .44)),
  logs((.6, .3), (.76, .38)),
  tiled((.78, .4), (.92, .48));

  const _Wall(this.wall, this.tower);
  final Shade wall, tower;
}

/// Lo que comparten todos los paisajes: roca, árboles y casas, con su relieve.
class LandBrush {
  LandBrush(this.b, this.noise) : k = b.unit, hy = b.horizon;

  final ReliefMap b;
  final Noise noise;
  final double k;
  final int hy;

  /// Prepara el pincel y devuelve el tono de día.
  double use(Shade c, double nx, double ny) {
    b.surface = (dark: c.$2, nx: nx, ny: ny, lamp: 0, lit: 0);
    return c.$1;
  }

  void put(num x, num y, Shade c, {double nx = 0, double ny = 0}) =>
      b.put(x, y, use(c, nx, ny));

  void rect(
    num x,
    num y,
    num w,
    num h,
    Shade c, {
    double nx = 0,
    double ny = 0,
  }) => b.rect(x, y, w, h, use(c, nx, ny));

  void disc(num x, num y, num rx, num ry, Shade c) =>
      b.disc(x, y, rx, ry, use(c, 0, 0));

  /// Relieve fino de la roca en un punto: facetas de unos pocos píxeles.
  (double, double) facets(double x, double y) {
    double at(double x, double y) => noise.soft(x * 8 / k + 300, y * 5 / k);
    final here = at(x, y);
    return (here - at(x + 1.3 * k, y), at(x, y + 1.3 * k) - here);
  }

  /// Barrancos que bajan de la cresta: [cut], lo hondo que está el punto, y [turn], hacia
  /// qué lado mira. [x] se cierra hacia arriba para que se abran en abanico.
  ({double cut, double turn}) gully(
    double x,
    double y, {
    double seed = 0,
    double wide = 3.4,
    double long = .9,
  }) {
    double at(double x) => noise.soft(x * wide / k + 90 + seed, y * long / k);
    final here = at(x);
    return (cut: here - .5, turn: here - at(x + 1.4 * k));
  }

  /// Volcán: laderas con barrancos en abanico, nieve por encima de [snow] y bruma al pie.
  void cone(
    double cx,
    double half,
    double height,
    Shade rock, {
    double blunt = 1.12,
    double power = 1.45,
    double crater = 0,
    double snow = .7,
  }) {
    final from = math.max(0, (cx - half).floor());
    for (var x = from; x < math.min(b.width, cx + half); x++) {
      final t = (x - cx) / half;
      final rough = noise.soft(x * 5 / k, cx) - .5;
      final slope = math.pow(math.max(0, 1 - t.abs()), power) * blunt;
      final rim = 1 - smoothstep(.04, .13, t.abs());
      final h =
          math.min(slope, 1) * height * (1 + rough * .12) - rim * crater * k;
      for (var y = (hy - h).floor(); y < hy; y++) {
        final up = (hy - y) / height, down = 1 - up;
        final g = gully((x - cx) / (1 + down * 1.5), y.toDouble(), seed: cx);
        final white = up > snow + g.cut * .55;
        final haze = smoothstep(.55, 1, down) * .12;
        // El costado de la derecha, un tono por debajo.
        final shade = smoothstep(-.1, .16, t + g.cut * .3) * .1;
        put(
          x,
          y,
          white
              ? (.92 - shade * 1.6 + g.cut * .12, .58 - shade)
              : (
                  rock.$1 - shade + haze + g.cut * .34,
                  rock.$2 - shade * .5 + haze * .5 + g.cut * .18,
                ),
          nx: t * .16 + g.turn * (white ? 1.2 : 2.2),
          ny: .06,
        );
      }
    }
  }

  /// Lomas de una ladera, unas delante de otras: cada una con su cresta a la luz, la cara
  /// clara a la izquierda, la otra en sombra y el pie oscuro donde la tapa la siguiente.
  /// Devuelve lo que suma al tono el punto que está a [down] de la cresta de la ladera.
  double knolls(double x, double down, double seed, {double wide = 52}) {
    // La cresta de la fila [i], en arcos que se cortan en pico.
    (double, double) row(int i) {
      final u =
          (x - b.span * .4) / k +
          i * wide * .43 +
          noise.soft(x * .6 / k, seed + i * 17) * wide * .8;
      final t = u % wide / wide * 2 - 1;
      final lift = 3 + noise.at((u / wide).floor() * 37, i * 29) * 7;
      return (i * 13.0 + 2 - (1 - t * t) * lift, t);
    }

    var from = 0.0, t = 0.0, next = double.infinity;
    for (var i = 1; i < 9; i++) {
      final (y, side) = row(i);
      if (y > down) {
        next = y;
        break;
      }
      from = y;
      t = side;
    }
    if (from == 0) return next - down < 1.6 ? -.2 : .02;
    final deep = down - from;
    if (deep < 1) return .24;
    if (next - down < 1.6) return -.24;
    // El corte entre las dos caras baja en curva.
    return t > .3 - deep * .05 ? -.17 : .05;
  }

  /// Pared de roca, en bloques: una repisa a la luz arriba, la cara clara a la izquierda, la
  /// otra en sombra y la grieta que los separa.
  void crag(int x, int y, double top, {double low = 0}) {
    // En los formatos pequeños, bloques mayores: los otros serían ruido.
    final unit = k < .6 ? k * 1.8 : k;
    final u = x / unit, v = (y - top) / unit;
    final sag = noise.soft(u * 1.6, 140) * 16 + noise.soft(u * 7, 60) * 4;
    final row = ((v + sag) / 17).floor(), down = (v + sag) % 17;
    final along =
        u +
        row * 7.3 +
        noise.soft(u * 1.3, row * 23.0) * 26 +
        (noise.soft(u * 3, v * 4) - .5) * 9;
    final cell = (along / 18).floor(), at = along % 18;
    final luck = noise.at(cell * 37, row * 53);
    final (fx, fy) = facets(x.toDouble(), y.toDouble());
    // La cara en sombra se abre hacia abajo, y cada bloque asoma distinto.
    final lit = at < 8 + luck * 7 - down * .3;
    final c = down < 1 && lit
        ? .6
        : at > 17
        ? .16
        : (lit ? .42 + luck * .1 : .27) - (down > 15.5 ? .08 : 0);
    put(
      x,
      y,
      (c - low, (c - low) * .55),
      nx: (lit ? -.06 : .06) + fx * .6,
      ny: .03 + fy * .3,
    );
  }

  /// Una loma: la cresta a la luz, el lado que baja a la derecha en sombra y vaguadas anchas.
  /// [top] da la altura de cada columna, y [folds] la cubre de lomas más pequeñas.
  void swell(
    int from,
    double Function(double x) top,
    Shade tone,
    double seed, {
    bool folds = false,
  }) {
    for (var x = from; x < b.width; x++) {
      final y0 = top(x.toDouble());
      final fall = ((top(x + 5.0 * k) - y0) / (5 * k)).clamp(-.6, .6);
      for (var y = y0.floor(); y < hy; y++) {
        final down = (y - y0) / k;
        final g = gully(
          x - down * .7 * k,
          y.toDouble(),
          seed: seed,
          wide: 1.1,
          long: .8,
        );
        final deep = smoothstep(1, 9, down);
        final fold = folds ? knolls(x.toDouble(), down, seed) : 0.0;
        final shade = folds
            ? -fold
            : smoothstep(-.05, .3, fall) * .09 - g.cut * .4 * deep;
        final foot = smoothstep(.6, 1, (y - y0) / (hy - y0 + 1)) * .07;
        final c = down * k < 1 ? .2 : -shade - foot - (tuft(x, y) ? .13 : 0);
        // La cara en sombra no baja de aquí: por debajo no cuajaría la nieve.
        final least = folds && fold > -.2 ? .33 : 0.0;
        put(
          x,
          y,
          ((tone.$1 + c).clamp(least, .94), tone.$2 + c * .5),
          nx: folds ? fold * .4 : fall * .22 + g.turn * 2.4 * deep,
          ny: .07,
        );
      }
    }
  }

  double floor(double x) => hy - cliffHeight(b, noise, x);

  /// Pinta una planta que mece el viento; [give] es cuánto cede.
  void grow(double x, double size, double give, void Function() draw) {
    // Las de la cala están quietas, y la que se adorna, también: lleva luces.
    if (b.land.kind == LandKind.cove || x == feastTree(b.land).$1 * b.span) {
      return draw();
    }
    b.grow((x: x, base: floor(x) + 2 * k, size: size, give: give), draw);
  }

  /// Una mata de hierba suelta: una raya corta.
  bool tuft(int x, int y) {
    final row = (y / k).floor();
    return noise.at((x / k / 3).floor() * 5 + row % 2, row * 7) > .86;
  }

  /// Hierba de una ladera: la cresta clara, el cuerpo liso, el pie en sombra y alguna mata.
  double turf(int x, int y, double top, double tone) {
    if (y < top + 1) return tone + .22;
    final foot = (y - top) / (hy - top + 1) > .72 ? .1 : 0.0;
    return tone - foot - (tuft(x, y) ? .16 : 0);
  }

  /// Pinta un suelo de hierba o de agua.
  void soil(Cover cover, void Function() draw) {
    b.cover = cover;
    draw();
    b.cover = Cover.still;
  }

  /// Pino, por capas.
  void pine(double x, double size) => grow(x, size, .13, () => _pine(x, size));

  void _pine(double x, double size) {
    final base = floor(x) + 2 * k;
    b.line(
      x,
      base - size * .3,
      x,
      base,
      use((.05, .05), 0, 0),
      thick: math.max(1, 1.4 * k),
    );
    for (var y = 0.0; y < size; y++) {
      final t = y / size;
      final layer = (t * 4.5) % 1;
      final half = (.8 + t * size * .24) * (.55 + layer * .6);
      for (var i = -half; i <= half; i++) {
        final n = noise.at((x + i * 7).round(), (y * 11).round());
        put(
          x + i,
          base - size * 1.05 + y,
          n > .42 ? (.2, .09) : (.09, .03),
          nx: i / half * .2,
          // La punta de cada rama asoma; lo de debajo queda a la sombra.
          ny: (layer - .45) * .16,
        );
      }
    }
  }

  void cypress(double x, double size) =>
      grow(x, size, .08, () => _cypress(x, size));

  void _cypress(double x, double size) {
    final base = floor(x) + 2 * k;
    for (var y = 0.0; y < size; y++) {
      final t = y / size;
      final half = math.sin(math.pow(t, .7) * math.pi * .86) * size * .15 + .3;
      for (var i = -half; i <= half; i++) {
        put(
          x + i,
          base - size + y,
          (.17, .08),
          nx: i / half * .17,
          ny: .05 - t * .1,
        );
      }
    }
  }

  /// Cada ventana se enciende en su momento.
  double kindle(double x, double y) =>
      ((noise.at((x / k * 31).round(), (y / k * 17).round()) - .2) / .6).clamp(
        .05,
        .95,
      );

  /// Algo que se enciende: [off] apagado y [on] encendido.
  void lampRect(
    num x,
    num y,
    num w,
    num h,
    double off,
    double when, {
    double on = 1,
  }) {
    b.surface = (dark: off, nx: 0, ny: 0, lamp: when, lit: on);
    b.rect(x, y, w, h, off);
  }

  void window(double x, double y) {
    final w = 3 * k, h = 4 * k, when = kindle(x, y);
    // Alféizar.
    if (w >= 2.6) rect(x - .5, y + h, w + 1, 1, (.6, .5));
    lampRect(x, y, w, h, .12, when);
    if (w >= 2.6) lampRect(x + w / 2, y, 1, h, .3, when, on: .5);
  }

  /// Copa redonda: tupida en verano, clara en otoño y solo ramas en invierno.
  void tree(double x, double size, Season season) =>
      grow(x, size, .15, () => _tree(x, size, season));

  void _tree(double x, double size, Season season) {
    final base = floor(x) + 2 * k, r = size * .36, cy = base - size * .66;
    b.line(
      x,
      base - size * .5,
      x,
      base,
      use((.06, .05), 0, 0),
      thick: math.max(1, 1.5 * k),
    );
    if (season == Season.winter) {
      for (var i = -3; i <= 3; i++) {
        final far = size * (.98 - i.abs() * .09);
        b.line(
          x,
          base - size * (.42 + i.abs() * .04),
          x + i * r * .36,
          base - far,
          use((.1, .06), 0, 0),
        );
      }
      return;
    }
    final (light, dark) = switch (season) {
      Season.autumn => ((.62, .3), (.4, .18)),
      Season.spring => ((.5, .26), (.24, .12)),
      _ => ((.32, .17), (.14, .06)),
    };
    for (var y = -r; y <= r; y++) {
      for (var i = -r; i <= r; i++) {
        final n = noise.at(
          ((x + i) * 7 / k).round(),
          ((y + 90) * 9 / k).round(),
        );
        if ((i * i + y * y) / (r * r) > .72 + n * .5) continue;
        put(
          x + i,
          cy + y,
          n > .55 ? light : dark,
          nx: i / r * .26,
          ny: -y / r * .2,
        );
      }
    }
  }

  /// Un cuerpo de edificio, como las casas: la cara de la izquierda a la luz, el costado en
  /// sombra y el canto de arriba claro. Sin contorno: del vecino lo separa la luz. Devuelve
  /// el ancho de la cara clara.
  double prism(
    double x,
    double base,
    double w,
    double h,
    Shade front,
    Shade side, {
    double part = .64,
    bool rim = true,
  }) {
    final left = x.roundToDouble(), foot = base.roundToDouble();
    final wide = math.max(2.0, w.roundToDouble()),
        y = (base - h).roundToDouble();
    final fw = math.max(1.0, (wide * part).roundToDouble()), sw = wide - fw;
    face(left, y, fw, foot - y, front, nx: -.05);
    face(left + fw, y, sw, foot - y, side, nx: .03);
    if (rim) {
      rect(left, y, fw, 1, (front.$1 * 1.08, front.$2 * 1.08), ny: .05);
      rect(left + fw, y, sw, 1, (side.$1 * 1.15, side.$2 * 1.15), ny: .05);
    }
    return fw;
  }

  /// Filas de ventanas centradas en una cara. [busy] es cuántas se encienden de noche y
  /// [clear], lo que se deja libre abajo para la puerta.
  void panes(
    double x,
    double y,
    double w,
    double h, {
    double row = 6,
    double column = 4,
    double glass = .05,
    double busy = .7,
    double clear = 6,
  }) {
    final left = x.roundToDouble(), top = y.roundToDouble();
    final pw = math.max(1.0, (2 * k).roundToDouble());
    final ph = math.max(1.0, (3 * k).roundToDouble());
    final dx = math.max(pw + 1, (column * k).roundToDouble());
    final dy = math.max(ph + 1, (row * k).roundToDouble());
    final count = ((w - 2 - pw) / dx).floor() + 1;
    if (count < 1) return;
    final from = left + ((w - (count - 1) * dx - pw) / 2).floor();
    final first = top + math.max(2.0, (2.4 * k).roundToDouble());
    for (var j = first; j + ph <= top + h - clear * k; j += dy) {
      for (var c = 0; c < count; c++) {
        final i = from + c * dx;
        final luck = noise.at((i / k * 13 + 90).round(), (j / k * 41).round());
        lampRect(i, j, pw, ph, glass, luck > busy ? 1 : kindle(i, j));
      }
    }
  }

  /// Puerta de las casas.
  void door(double x, double base) {
    final h = (4.6 * k).roundToDouble();
    final w = math.max(1.0, (2.2 * k).roundToDouble());
    rect(x.roundToDouble(), base.roundToDouble() - h, w, h, (.05, .03));
  }

  void chimney(double x, double y, double w) => rect(
    x + w * .34 - 2.4 * k,
    y - 5 * k,
    2.4 * k,
    5 * k,
    (.6, .36),
    nx: -.16,
  );

  /// Tejado a dos aguas con hileras de tejas; [steep] lo hace más empinado.
  void gable(
    double x,
    double y,
    double w,
    double rh,
    Shade tiles, {
    double steep = .3,
    double eaves = 1.5,
  }) {
    for (var j = 0.0; j < rh; j++) {
      final inset = (1 - j / rh) * w * steep;
      for (var i = -eaves * k + inset; i < w + eaves * k - inset; i++) {
        put(
          x + i,
          y - rh + j,
          j < 1
              ? (tiles.$1 * 2, tiles.$2 * 2.4)
              : _tiled(tiles, j, side: i > w * .7),
          nx: i > w * .7 ? .12 : -.13,
          ny: .1,
        );
      }
    }
    rect(x - eaves * k, y, w + eaves * 2 * k, 1, (.16, .06));
  }

  /// Una hilera de tejas de cada dos, más oscura; el faldón del costado, en sombra.
  Shade _tiled(Shade c, double j, {bool side = false}) {
    final dim = (j / math.max(1, k)).floor().isOdd ? .55 : (side ? .8 : 1.0);
    return (c.$1 * dim, c.$2 * dim);
  }

  /// Una pared sin contorno: en sombra bajo el alero, clara en medio y apagada hacia el pie.
  void face(double x, double y, double w, double h, Shade c, {double nx = 0}) {
    for (var j = 0.0; j < h; j++) {
      final low = smoothstep(.6, 1, j / h) * .09, high = j < 1 ? .2 : 0.0;
      final tone = 1 - low - high;
      rect(x, y + j, w, 1, (c.$1 * tone, c.$2 * tone), nx: nx, ny: .03);
    }
  }

  /// Asienta en el terreno lo que se apoya en [base]: el suelo tapa el pie a trozos, la sombra
  /// cae hacia la derecha y, si [green], crecen matas en las esquinas.
  void settle(double x, double w, double base, {bool green = true}) {
    final from = x.floor() - 1, to = (x + w).ceil() + 1, y0 = base.floor();
    for (var i = from; i < to; i++) {
      final n = noise.at((i * 11 / k).round(), y0 * 3);
      final up = (n * 2.4 * k - .7 * k).round();
      for (var j = 0; j < up; j++) {
        b.bury(i, y0 - 1 - j, y0 + 1 + j);
      }
    }
    final long = (w * .75).round(), deep = math.max(1, (4 * k).round());
    for (var j = 0; j < deep; j++) {
      for (var i = j * 2; i < w + long * (1 - j / deep) * .5; i++) {
        final far = smoothstep(w * .8, w + long * .5, i.toDouble());
        b.dim(from + 1 + i, y0 + j, .3 * (1 - j / deep) * (1 - far));
      }
    }
    if (!green || k < .6) return;
    _clump(x - 1.4 * k, y0, 1.5);
    _clump(x + w + .6 * k, y0, 2.1);
  }

  /// Una mata de radio [r] con el pie en [y0].
  void _clump(double at, int y0, double r) {
    final wide = r * k * (.8 + noise.at(at.round() * 13, 7) * .5);
    for (var j = -wide; j <= wide * .6; j++) {
      for (var i = -wide * 1.3; i <= wide * 1.3; i++) {
        final n = noise.at(((at + i) * 9).round(), ((j + 40) * 11).round());
        if (i * i / 1.7 + j * j > wide * wide * (.6 + n * .5)) continue;
        put(
          at + i,
          y0 + j,
          j < -wide * .2 && i < wide * .4 ? (.38, .17) : (.22, .1),
          nx: i / wide * .12,
          ny: .04,
        );
      }
    }
  }

  /// Casa a dos aguas: a la izquierda, la pared larga a la luz bajo el faldón entero del
  /// tejado; a la derecha, el hastial en sombra. Sin contorno: la separa la luz. Con
  /// [floors], de varios pisos, con esa separación.
  void gabled(
    Plot at, {
    Shade front = wall,
    Shade side = wallSide,
    Shade tiles = (.25, .1),
    int steep = 1,
    double stilts = 0,
    Shade? trim,
    Shade? footing,
    bool straw = false,
    double floors = 0,
  }) {
    final (x, y, w, _, base) = at;
    // Impar, para que el pico acabe en un punto. En las de pisos, más estrecho.
    final gw = (w * (floors > 0 ? .17 : .2)).round() * 2 + 1.0, lw = w - gw;
    final mid = (gw - 1) / 2, up = (mid + 1) * steep;
    final foot = base - stilts * k, tall = foot - y;
    if (stilts > 0) {
      for (final i in const [.04, .5, .92]) {
        rect(x + w * i, foot, 1, base - foot + 2 * k, (.18, .08));
      }
      rect(x - k, foot, w + 2 * k, 1, (.6, .3));
    }
    for (var j = 0.0; j < up; j++) {
      final reach = (j / steep).floorToDouble();
      rect(x + lw + mid - reach, y - up + j, reach * 2 + 1, 1, side);
    }
    face(x, y, lw, tall, front, nx: -.05);
    face(x + lw, y - 1, gw, tall + 1, side, nx: .03);
    if (footing case final c?) {
      final high = (tall * .45).roundToDouble();
      face(x, foot - high, lw, high, c, nx: -.05);
      face(x + lw, foot - high, gw, high, (c.$1 * .75, c.$2 * .55));
    }
    // El faldón: a la luz en la cumbrera y cada vez más oscuro hacia el alero.
    for (var j = 0.0; j <= up; j++) {
      final step = (j / steep).floorToDouble();
      final left = x + mid - step, right = x + lw + mid - step;
      final last = j >= up;
      final tone = j < 1 ? 1.5 : (last ? .5 : 1.0);
      for (var i = left - (last ? 1 : 0); i <= right; i++) {
        if (straw && last && (i / math.max(1, k)).floor().isOdd) continue;
        put(i, y - up + j, (tiles.$1 * tone, tiles.$2 * tone), ny: .04);
      }
      // La otra vertiente, como un canto.
      final edge = (tiles.$1 * .8, tiles.$2 * .8);
      put(x + lw + mid + step + 1, y - up + j, edge);
    }
    final dw = math.max(1.0, (2.2 * k).roundToDouble());
    final dh = (4.6 * k).roundToDouble();
    rect(x + (1.6 * k).round(), foot - dh, dw, dh, (.05, .03));
    if (floors > 0) {
      panes(x, y, lw, tall, row: floors);
      return panes(x + lw, y, gw, tall, row: floors);
    }
    // En las estrechas, solo la puerta.
    if (lw >= 8 * k) _pane(x + lw - 3.6 * k, y + 2.4 * k, trim);
    if (gw >= 5) _pane(x + lw + mid - .6 * k, y + 1.4 * k, trim);
  }

  /// Ventana: un hueco que se enciende, con alféizar si [trim] lo da.
  void _pane(double x, double y, Shade? trim) {
    final px = x.roundToDouble(), py = y.roundToDouble();
    final w = math.max(1.0, (2 * k).roundToDouble());
    final h = math.max(1.0, (3 * k).roundToDouble());
    if (trim != null && k >= .75) rect(px, py + h, w, 1, trim);
    lampRect(px, py, w, h, .05, kindle(x, y));
  }

  /// Casa de azotea: un cubo a dos caras y otro más pequeño encima, con el canto a la luz.
  void _flat(
    Plot at, {
    Shade front = wall,
    Shade side = wallSide,
    bool beams = false,
  }) {
    final (x, y, w, h, base) = at;
    final fw = (w * .62).roundToDouble();
    final up = (3.4 * k).roundToDouble(), room = (w * .42).roundToDouble();
    final rx = x + w - room - 1, half = (room * .55).roundToDouble();
    // El cuarto de arriba, algo apagado para que no se funda con el canto.
    face(rx, y - up, half, up, (front.$1 * .84, front.$2 * .8), nx: -.05);
    face(rx + half, y - up, room - half, up, (side.$1 * .84, side.$2 * .8));
    rect(rx, y - up, room, 1, (front.$1 * .95, front.$2 * .9));
    face(x, y, fw, base - y, front, nx: -.05);
    face(x + fw, y, w - fw, base - y, side, nx: .03);
    rect(x, y, fw, 1, front, ny: .05);
    rect(x + fw, y, w - fw, 1, (side.$1 * 1.15, side.$2 * 1.15), ny: .05);
    if (beams && k >= .6) {
      for (var i = 1.0; i < fw - 1; i += 2 * math.max(1, k)) {
        rect(x + i, y + 2 * k, 1, 1, (.4, .15));
      }
    }
    final dw = math.max(1.0, (2.2 * k).roundToDouble());
    final dh = (4.6 * k).roundToDouble();
    rect(x + (1.6 * k).round(), base - dh, dw, dh, (.05, .03));
    if (fw >= 8 * k) _pane(x + fw - 3 * k, y + 3 * k, null);
    _pane(x + fw + (w - fw) / 2 - k, y + 3 * k, null);
  }

  /// Choza redonda, con tejado de paja en punta.
  void _roundHut(double x, double y, double w, double h, double base) {
    final cx = x + w / 2, top = y + 2 * k;
    for (var i = -w * .4; i <= w * .4; i++) {
      final clay = i > w * .1 ? (.5, .22) : (.8, .4);
      rect(cx + i, top, 1, base - top, clay, nx: i / w * .3);
    }
    for (var j = 0.0; j < 9 * k; j++) {
      final half = 1 + j / 9 * w * .62 / k;
      for (var i = -half; i <= half; i++) {
        // La paja, a la luz por un lado y en sombra por el otro, con el borde oscuro.
        final layer = j > 8 * k - 1;
        final dim = i > half * .1 ? .55 : 1.0;
        put(
          cx + i,
          top - 8 * k + j,
          layer ? (.12, .05) : (.4 * dim, .2 * dim),
          nx: i / half * .08,
          ny: .03,
        );
      }
    }
    lampRect(cx - 1.3 * k, base - 5 * k, 2.8 * k, 5 * k, .14, kindle(x, y));
  }

  /// Yurta: paredes bajas de fieltro, una cenefa, techo de cono y el tubo de la estufa.
  void yurt(double x, double y, double w, double h) {
    final cx = x + w / 2, half = w / 2, base = y + h, walls = h * .56;
    rect(x + w * .34 - 1.8 * k, y - 4 * k, 1.4 * k, 7 * k, (.14, .06));
    for (var j = 0.0; j < h - walls; j++) {
      final t = j / (h - walls), wide = half * (.16 + .9 * math.sqrt(t));
      for (var i = -wide; i <= wide; i++) {
        final seam = (i / wide * 3).abs() % 1 < .16;
        put(
          cx + i,
          y + j,
          i > wide * .2
              ? (seam ? (.5, .22) : (.72, .34))
              : (seam ? (.7, .4) : (.96, .6)),
          nx: i / wide * .08,
          ny: .1,
        );
      }
    }
    for (var i = -half; i <= half; i++) {
      final nx = i / half * .1;
      final side = i > half * .2;
      rect(
        cx + i,
        base - walls,
        1,
        walls,
        side ? (.56, .26) : (.86, .52),
        nx: nx,
      );
      final band = (i / k).floor() % 3 == 0;
      rect(
        cx + i,
        base - walls + k,
        1,
        math.max(1, 1.5 * k),
        band ? (.7, .4) : (.32, .15),
        nx: nx,
      );
    }
    lampRect(cx - 1.4 * k, base - 4.6 * k, 3 * k, 4.6 * k, .16, kindle(x, y));
  }

  /// Casa de canal: fachada estrecha con frontón escalonado y, detrás, el costado en sombra
  /// bajo su tejado.
  void _canalHouse(Plot at, Shade front, Shade side) {
    final (x, y, w, h, base) = at;
    final fw = (w * .68).roundToDouble();
    final up = (2 * k).roundToDouble().clamp(1.0, 9.0);
    // El tejado, que asoma por detrás del frontón.
    for (var j = 0.0; j < up * 2; j++) {
      final to = x + w - 1 - (j / 2).floor();
      rect(x + fw / 2, y - 1 - j, to - x - fw / 2 + 1, 1, (.25, .1), ny: .04);
    }
    prism(x, base, w, h, front, side, part: fw / w, rim: false);
    rect(x + fw, y, w - fw, 1, (side.$1 * .6, side.$2 * .6));
    // Escalones, cada uno con el remate a la luz.
    for (var i = 0; i < 3; i++) {
      final step = fw - (i + 1) * 2 * math.max(1, k.round()), top = y - i * up;
      if (step < 1) break;
      rect(x + (fw - step) / 2, top - up, step, up, front, nx: -.05);
      rect(x + (fw - step) / 2, top - up, step, 1, wall, ny: .05);
    }
    panes(x, y - k, fw, h + k, row: 5, column: 3);
    door(x + (fw / 2 - 1.1 * k).round(), base);
  }

  /// Árbol de tronco alto y copa ancha y llana: ceiba o acacia.
  void umbrella(double x, double size, double spread) =>
      grow(x, size * k, .05, () => _umbrella(x, size, spread));

  void _umbrella(double x, double size, double spread) {
    final base = floor(x) + 3 * k, up = math.min(size * k, hy * .56);
    for (var j = 0.0; j < up; j++) {
      // Se abre en raíces al llegar al suelo.
      final half = (1.7 + math.pow(j / up, 9) * 5) * k * math.min(1, spread);
      for (var i = -half; i <= half; i++) {
        put(x + i, base - up + j, (.24, .12), nx: i / half * .24);
      }
    }
    final step = 1 / math.max(1, k);
    for (final (dx, dy, rx, ry) in const [
      (-9.0, 3.0, 12.0, 5.0),
      (9.0, 2.0, 12.0, 5.5),
      (0.0, -2.0, 14.0, 6.0),
    ]) {
      final wide = rx * spread, high = ry * math.max(.6, spread);
      for (var j = -high; j <= high; j += step) {
        for (var i = -wide; i <= wide; i += step) {
          final n = noise.at(((x + i) * 7).round(), (j * 9 + 400).round());
          // Llana por debajo.
          final d =
              i * i / (wide * wide) + j * j / (high * high) * (j > 0 ? 2.6 : 1);
          if (d > .8 + n * .3) continue;
          put(
            x + (dx * spread + i) * k,
            base - up + (dy * spread + j) * k,
            n > .55 ? (.36, .18) : (.2, .09),
            nx: i / wide * .22,
            ny: -j / high * .16,
          );
        }
      }
    }
  }

  /// Palmera, de tronco algo curvo.
  void palm(double x, double size) => grow(x, size, .16, () => _palm(x, size));

  void _palm(double x, double size) {
    final base = floor(x) + 2 * k, lean = size * .12;
    for (var j = 0.0; j < size; j++) {
      final t = j / size;
      rect(x + lean * t * t, base - j, math.max(1, 1.4 * k), 1, (.24, .12));
    }
    final tx = x + lean, ty = base - size, long = size * .4;
    for (final (i, a) in const [-.35, .15, .75, 1.57, 2.4, 3.0, 3.5].indexed) {
      for (var t = 0.0; t <= 1; t += .5 / long) {
        final px = tx + math.cos(a) * long * t;
        final py = ty - math.sin(a) * long * t * .8 + t * t * long * .55;
        final (light, dark) = i.isEven ? (.3, .15) : (.2, .09);
        rect(
          px,
          py,
          1,
          math.max(1, (1 - t) * 1.8 * k),
          (light, dark),
          nx: math.cos(a) * .18,
          ny: .05,
        );
      }
    }
  }

  /// La fachada mira al mar, a la izquierda; el costado, a la roca.
  void house((double, double, double, double, int) house) {
    final (at, drop, w0, h0, kind) = house;
    final w = (w0 * k).roundToDouble(), h = (h0 * k).roundToDouble();
    final x = (at * b.span).roundToDouble();
    final base = houseBase(b, noise, x, w, drop).roundToDouble(), y = base - h;
    final place = (x, y, w, h, base);
    if (k < .6 && const {0, 1, 2, 5, 6, 7}.contains(kind)) {
      return _tinyHouse((x + w / 2).round(), kind);
    }
    if (hasChimney(kind) && kind != 9 && kind != 4) {
      final (dx, up) = chimneyOf(house);
      final top = base - up * k, wide = math.max(1.0, 2.4 * k);
      rect(x + dx * k - wide / 2, top, wide, up * k - h, (.7, .42), nx: -.12);
      rect(x + dx * k - wide / 2, top, wide, 1, (.2, .08));
    }
    void rest() => settle(
      x,
      w,
      base,
      green: !const {LandKind.desert, LandKind.ice}.contains(b.land.kind),
    );
    switch (kind) {
      case 0:
        _flat(place);
        return rest();
      case 1:
        gabled(place);
        return rest();
      case 2:
        gabled(place, front: (.86, .42), side: (.68, .25), footing: wall);
        return rest();
      case 5:
        // Sobre la arena clara, el costado más oscuro: si no, se funde.
        final side = b.land.kind == LandKind.desert
            ? const (.46, .2)
            : const (.66, .25);
        _flat(place, front: (.92, .46), side: side, beams: true);
        return rest();
      case 6:
        return gabled(
          place,
          front: (.88, .42),
          side: (.66, .24),
          stilts: 3,
          straw: true,
        );
      case 7:
        gabled(
          place,
          front: (.92, .48),
          side: (.7, .27),
          steep: gableSteep(kind),
          trim: (.9, .54),
        );
        return rest();
      case 8:
        _roundHut(x, y, w, h, base);
        return rest();
      case 9:
        yurt(x, y, w, h);
        return rest();
      case 10:
        final pale = (at * 1000).round() % 4 > 1;
        return _canalHouse(place, pale ? wall : const (.8, .42), const (
          .46,
          .22,
        ));
    }
    // En la ciudad, las altas de color y las de tejado encaladas, que van delante.
    const side = (.46, .22);
    if (kind == 4) {
      const front = (.76, .4);
      chimney(x, y, w);
      final fw = prism(x, base, w, h, front, side);
      panes(x, y, fw, h);
      panes(x + fw, y, w - fw, h);
      door(x + (1.6 * k).round(), base);
    } else {
      gabled(place, side: side, floors: 6);
    }
  }

  /// Las casas del lugar. En los formatos pequeños, una por bancal: más se amontonan. La
  /// ciudadela lleva además la muralla.
  void town() {
    for (final (h, always) in housesOf(b.land)) {
      if (k >= .6 || always) house(h);
    }
    if (isCitadel(b.land)) _rampart();
  }

  /// La muralla: a la derecha del pueblo, sube la colina en escalera. Los tramos son llanos y
  /// desiguales: se cortan donde la ladera sube. Queda por debajo de las casas, para que se vea
  /// sin taparlas, y cada tramo llega hasta el pie del anterior, así que no hay ninguno suelto.
  void _rampart() {
    final tiny = k < .6, make = _wallOf(b.land.kind);
    final most = tiny ? 4.0 : 16 * k, least = tiny ? 2.0 : 6 * k;
    // El pie de las casas que tiene encima.
    final homes = [
      for (final ((at, drop, w, _, _), always) in housesOf(b.land))
        if (!tiny || always)
          (
            from: at * b.span - 2 * k,
            to: at * b.span + (w + 2) * k,
            foot: houseBase(b, noise, at * b.span, w * k, drop),
          ),
    ];
    // Hasta dónde puede subir en una columna.
    double crest(int x) {
      final up = cliffHeight(b, noise, x.toDouble());
      double y = hy - math.min(up * .66, up - 5 * k);
      for (final h in homes) {
        if (x >= h.from && x <= h.to) y = math.max(y, h.foot + 3 * k);
      }
      return math.min(y, hy.toDouble() - least);
    }

    bool free(num from, num to) =>
        homes.every((h) => to < h.from || from > h.to);

    final thick = tiny ? 4 : (10 * k).round();
    var x0 = (.755 * b.span).round(), foot = 0, last = -b.width;
    while (x0 < b.width) {
      var x1 = x0, high = crest(x0), low = high;
      while (x1 < b.width && x1 - x0 < 24 * k) {
        final y = crest(x1);
        final over = math.max(low, y) - math.min(high, y) > 4 * k;
        if (over && x1 - x0 >= 8 * k) break;
        high = math.min(high, y);
        low = math.max(low, y);
        x1++;
      }
      // Lo que sobra al final no da para otro tramo.
      if (b.width - x1 < 6 * k) x1 = b.width;
      final top = low.round(), end = math.min(hy, (low + most).round());
      _curtain(x0, x1, top, end, make);
      final tower = last < 0 || x0 - last >= 20 * k && free(x0, x0 + thick);
      if (tower) {
        final up = tiny ? 1 : (5 * k).round();
        final to = math.min(hy, math.max(foot, end + (tiny ? 0 : k.round())));
        _curtain(x0, x0 + thick, top - up, to, make, tower: true);
        // Las matas tapan la junta con el suelo; en lo seco, no.
        if (!tiny && make != _Wall.mud) {
          _clump(x0 - .6 * k, _rootOf(x0, top, to, make), 1.7);
          _clump(x0 + thick + k, _rootOf(x0 + thick, top, to, make), 2.3);
        }
        last = x0;
      } else if (foot > end) {
        // El escalón, macizo.
        _curtain(x0, x0 + math.max(2, (4 * k).round()), top, foot, make);
      }
      foot = end;
      x0 = x1;
    }
  }

  /// De qué es la muralla en cada paisaje.
  _Wall _wallOf(LandKind kind) => switch (kind) {
    LandKind.north || LandKind.forest || LandKind.jungle => _Wall.logs,
    LandKind.desert || LandKind.savanna || LandKind.steppe => _Wall.mud,
    LandKind.plateau => _Wall.blocks,
    LandKind.rice => _Wall.tiled,
    _ => _Wall.stone,
  };

  /// Fila en la que el terreno tapa el muro: sube y baja a trozos, así que el pie nunca es
  /// una línea recta. En lo seco, la arena se amontona en lomas suaves.
  int _rootOf(int x, int top, int end, _Wall make) {
    if (k < .6) return end;
    final soft = noise.soft(x * 2.2 / k, 210);
    final rough = make == _Wall.mud
        ? 0.0
        : noise.at((x / (2 * k)).floor() * 7, 211) * 3 * k;
    final bite = ((soft - .25) * 15 * k + rough).clamp(0.0, (end - top) * .5);
    return end - bite.round();
  }

  /// Un lienzo de [top] a [end]; el torreón es más claro y se apaga hacia la derecha.
  void _curtain(
    int x0,
    int x1,
    int top,
    int end,
    _Wall make, {
    bool tower = false,
  }) {
    final tiny = k < .6, tooth = tiny ? 1 : math.max(1, (2 * k).round());
    final line = math.max(1, k.round()), high = math.max(1, end - top);
    final stone = tower ? make.tower : make.wall;
    // El alero de tejas sobresale a los lados del torreón.
    final eaves = make == _Wall.tiled && tower && !tiny ? line : 0;
    for (var x = x0 - eaves; x < x1 + eaves; x++) {
      final i = x - x0;
      final up = switch (make) {
        // Troncos en punta, de tres en tres.
        _Wall.logs => tiny ? i % 2 : (i % (3 * line) ~/ line == 1 ? line : 0),
        // El barro, con almenas anchas y separadas.
        _Wall.mud => i % (tooth * 3) < tooth ? tooth : 0,
        _Wall.tiled || _Wall.blocks => 0,
        _Wall.stone => (i ~/ tooth).isEven ? tooth : 0,
      };
      final turn = tower ? math.max(0.0, i / (x1 - x0) - .4) * .8 : 0.0;
      final root = _rootOf(x, top, end, make);
      for (var y = top - up; y < root; y++) {
        final down = y - top, low = (down / high).clamp(0.0, 1.0);
        var dim = turn + low * .24;
        // El tejadillo del torreón, más alto.
        final tiles = (tower && !tiny ? 4 : 2) * line;
        switch (make) {
          case _Wall.stone || _Wall.mud:
            // La sombra bajo las almenas.
            if (down >= tooth && down < tooth + line) dim += .26;
          case _Wall.logs:
            // La junta entre troncos y el travesaño que los ata.
            if (!tiny && i % (3 * line) ~/ line == 2) dim += .36;
            if (down >= 3 * line && down < 4 * line) dim += .16;
          case _Wall.blocks:
            // Sillares grandes, a soga, con el remate a la luz.
            final row = down ~/ (4 * line);
            final joint =
                down % (4 * line) >= 3 * line ||
                (i + row * 3 * line) % (6 * line) < line;
            if (!tiny && joint && down >= line) dim += .24;
            if (down < line) dim -= .16;
          case _Wall.tiled:
            if (down < tiles) {
              // El tejadillo, con la cumbrera clara.
              put(x, y, down < line ? const (.4, .2) : const (.2, .09));
              continue;
            }
            if (i < 0 || x >= x1) continue;
        }
        put(x, y, (
          (stone.$1 - dim).clamp(.06, 1),
          math.max(.08, stone.$2 - dim * .6),
        ));
      }
      if (tiny) continue;
      // La sombra con la que apoya.
      for (var j = 0; j < 2 * line; j++) {
        b.dim(x, root + j, .24 * (1 - j / (2 * line)));
      }
    }
  }

  /// La casa en los formatos pequeños: tejado, dos caras y un hueco. Más no cabe.
  void _tinyHouse(int cx, int kind) {
    final flat = kind == 0 || kind == 5, wide = k < .42 ? 6 : 8;
    final tall = k < .42 ? 3 : 4, lit = wide ~/ 2 + 1;
    final x = cx - wide ~/ 2;
    // Hasta el punto más bajo de su trozo de ladera, para que no quede una esquina en el aire.
    var base = 0;
    for (var i = x; i < x + wide; i++) {
      base = math.max(base, floor(i.toDouble()).round() + 1);
    }
    final y = base - tall;
    rect(x, y, lit, tall, wall);
    rect(x + lit, y, wide - lit, tall, wallSide);
    if (flat) {
      rect(x + lit - 1, y - 2, wide - lit, 2, (.76, .3));
    } else {
      const roof = (.25, .08);
      rect(x, y - 1, wide, 1, roof);
      rect(x + 1, y - 2, wide - 2, 1, roof);
      if (kind == 7) rect(x + 2, y - 3, wide - 4, 1, roof);
    }
    lampRect(x + 1, base - 2, 1, 2, .05, kindle(x.toDouble(), 2));
    lampRect(x + lit + 1, y + 1, 1, 1, .05, kindle(x.toDouble(), 9));
  }

  /// Ermita con cúpula y espadaña.
  void chapel(double x, double drop) {
    final base = floor(x) + (drop + 4) * k, w = 13 * k, h = 14 * k;
    final cx = x + w / 2;
    dome(cx, base - h, w * .42, 6.5 * k, (.4, .2), .3);
    rect(cx - .5, base - h - 10 * k, 1, 4 * k, (.12, .4));
    rect(cx - 1.5 * k, base - h - 8.6 * k, 3 * k, 1, (.12, .4));
    face(x, base - h, w, h, wall, nx: -.1);
    face(x + w * .7, base - h, w * .3, h, wallSide, nx: .05);
    rect(x - k, base - h, w + 2 * k, 1.4 * k, wall, ny: .14);
    // Puerta y óculo, centrados en la fachada.
    final fx = x + w * .35;
    disc(fx, base - 4 * k, 2.2 * k, 3 * k, (.14, .06));
    rect(fx - 2.2 * k, base - 4 * k, 4.4 * k, 4 * k, (.14, .06));
    b.surface = (dark: .2, nx: 0, ny: 0, lamp: kindle(x, base), lit: 1);
    b.disc(fx, base - h * .66, 1.7 * k, 1.7 * k, .2);
    if (k >= .6) settle(x, w, base);
  }

  /// Media esfera.
  void dome(double cx, double cy, double rx, double ry, Shade c, double bump) {
    for (var y = (cy - ry).floor(); y <= cy + ry; y++) {
      for (var x = (cx - rx).floor(); x <= cx + rx; x++) {
        final dx = (x + .5 - cx) / rx, dy = (y + .5 - cy) / ry;
        if (dx * dx + dy * dy > 1) continue;
        put(x, y, c, nx: dx * bump, ny: -dy * bump * .8);
      }
    }
  }
}

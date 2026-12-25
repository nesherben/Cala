import 'dart:math' as math;

import '../../domain/landscape.dart';
import '../noise.dart';
import '../relief_map.dart';
import 'land_plan.dart';

/// Tono de día y de noche.
typedef Shade = (double, double);

/// Pared encalada.
const wall = (.86, .54);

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

  /// Bloque con sus ventanas en filas. Alguna no se enciende nunca.
  void block(
    double x,
    double base,
    double w,
    double h,
    Shade front,
    Shade side, {
    double top = 3,
    double row = 4.2,
    double column = 3.2,
    double glass = .3,
    double busy = .7,
  }) {
    final y = base - h, sideW = w * .28;
    rect(x - 1, y, w + 2, h, (.2, .07));
    rect(x, y, w, h, front, nx: -.17, ny: .03);
    rect(x + w - sideW, y, sideW, h, side, nx: .24, ny: .03);
    // En los formatos pequeños, las que quepan sin emborronarse.
    final dx = math.max(2.0, column * k), dy = math.max(2.0, row * k);
    final gw = math.max(1.0, 1.5 * k), gh = math.max(1.0, 2.2 * k);
    for (var j = y + math.max(1.0, top * k); j < base - gh - 1; j += dy) {
      for (var i = x + gw * .7; i < x + w - gw * .6; i += dx) {
        final n = noise.at((i / k * 31).round(), (j / k * 17).round());
        final luck = noise.at((i / k * 13 + 90).round(), (j / k * 41).round());
        lampRect(
          i,
          j,
          gw,
          gh,
          glass,
          luck > busy ? 1 : ((n - .2) / .6).clamp(.05, .95),
          on: .97,
        );
      }
    }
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
          j < 1 ? (tiles.$1 * 2, tiles.$2 * 2.4) : tiles,
          nx: i > w * .7 ? .2 : -.13,
          ny: .1,
        );
      }
    }
    rect(x - eaves * k, y, w + eaves * 2 * k, 1, (.16, .06));
  }

  /// Casa de madera: planta baja de piedra, balcón y tejado ancho.
  void _chalet(double x, double y, double w, double h, double base) {
    const wood = (.36, .18);
    rect(x - 1, y, w + 2, h, (.12, .05));
    rect(x, y, w, h, wood, nx: -.17, ny: .03);
    rect(x + w * .7, y, w * .3, h, (.3, .15), nx: .24, ny: .03);
    rect(x, base - h * .4, w, h * .4, (.78, .46), nx: -.12, ny: .03);
    rect(x - k, base - h * .45, w + 2 * k, 1, (.62, .34));
    chimney(x, y - 1.5 * k, w);
    gable(x, y, w, 6 * k, (.2, .09), steep: .42, eaves: 2.6);
    window(x + w * .5, y + 1.5 * k);
    rect(x + k, base - 4 * k, 2.4 * k, 4 * k, (.16, .07));
  }

  /// Casa de adobe: un cubo liso con azotea y las vigas asomando.
  void _adobe(double x, double y, double w, double h, double base) {
    rect(x - 1, y, w + 2, h, (.2, .07));
    rect(x, y, w, h, (.6, .33), nx: -.17, ny: .03);
    rect(x + w * .7, y, w * .3, h, (.5, .28), nx: .24, ny: .03);
    rect(x - k * .6, y - 1.2 * k, w + 1.2 * k, 1.6 * k, (.66, .36), ny: .14);
    if (k >= .6) {
      for (var i = 2.0; i < w / k - 2; i += 3) {
        rect(x + i * k, y + 1.6 * k, 1, 1, (.2, .1));
      }
    }
    window(x + w * .56, y + 4 * k);
    rect(x + k, base - 5.4 * k, 2.6 * k, 5.4 * k, (.18, .08));
  }

  /// Cabaña sobre pilotes, con tejado de palma.
  void _hut(double x, double y, double w, double h, double base) {
    final up = 4 * k;
    for (final i in const [.08, .48, .88]) {
      rect(x + w * i, base - up, 1, up + 2 * k, (.12, .05));
    }
    final top = y - up * .4, body = base - up - top;
    rect(x - 1, top, w + 2, body, (.14, .06));
    rect(x, top, w, body, (.56, .3), nx: -.17, ny: .03);
    rect(x + w * .7, top, w * .3, body, (.46, .25), nx: .24, ny: .03);
    rect(x - k, base - up, w + 2 * k, 1, (.66, .34));
    gable(x, top, w, 7 * k, (.34, .15), steep: .34, eaves: 2.6);
    window(x + w * .52, top + 1.5 * k);
  }

  /// Casa de madera del norte: pintada, con marcos blancos y tejado muy empinado.
  void _cabin(double x, double y, double w, double h, double base, double at) {
    final paint = at * 100 % 3 < 1.5 ? (.48, .27) : (.62, .36);
    rect(x - 1, y, w + 2, h, (.14, .05));
    rect(x, y, w, h, paint, nx: -.17, ny: .03);
    rect(
      x + w * .7,
      y,
      w * .3,
      h,
      (paint.$1 * .85, paint.$2 * .85),
      nx: .24,
      ny: .03,
    );
    rect(x, y, 1, h, (.86, .5));
    chimney(x, y - 2 * k, w);
    gable(x, y, w, 8 * k, (.2, .09), steep: .4);
    rect(x + w * .5, y + 2 * k, 4.6 * k, 5 * k, (.86, .5));
    window(x + w * .5 + .8 * k, y + 2.5 * k);
    rect(x + k, base - 5 * k, 2.6 * k, 5 * k, (.86, .46));
  }

  /// Choza redonda, con tejado de paja en punta.
  void _roundHut(double x, double y, double w, double h, double base) {
    final cx = x + w / 2, top = y + 2 * k;
    for (var i = -w * .4; i <= w * .4; i++) {
      rect(cx + i, top, 1, base - top, (.62, .34), nx: i / w * .5);
    }
    for (var j = 0.0; j < 9 * k; j++) {
      final half = 1 + j / 9 * w * .62 / k;
      for (var i = -half; i <= half; i++) {
        final straw = noise.at((i * 5 / k).round(), (j / k).round()) > .6;
        put(
          cx + i,
          top - 8 * k + j,
          straw ? (.44, .2) : (.3, .13),
          nx: i / half * .2,
          ny: .08,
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
          seam ? (.6, .34) : (.9, .56),
          nx: i / wide * .24,
          ny: .1,
        );
      }
    }
    for (var i = -half; i <= half; i++) {
      final nx = i / half * .3;
      rect(cx + i, base - walls, 1, walls, (.84, .52), nx: nx);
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

  /// Casa de canal: fachada estrecha, ventanas en filas y frontón escalonado.
  void _canalHouse(
    double x,
    double y,
    double w,
    double h,
    double base,
    double at,
  ) {
    final tone = at * 1000 % 3 < 1 ? (.36, .19) : (.6, .35);
    block(
      x,
      base,
      w,
      h,
      tone,
      (tone.$1 * .84, tone.$2 * .84),
      row: 5,
      column: 3.4,
      glass: .14,
      busy: .55,
    );
    // Escalones, con el remate blanco.
    for (var i = 0; i < 3; i++) {
      final step = w * (.78 - i * .26), top = y - (i + 1) * 2.2 * k;
      rect(x + (w - step) / 2, top, step, 2.4 * k, tone, nx: -.12);
      rect(x + (w - step) / 2, top, step, 1, (.9, .54), ny: .1);
    }
    rect(x + w * .36, base - 4.6 * k, 2.6 * k, 4.6 * k, (.14, .06));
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
    final x = at * b.span, w = w0 * k, h = h0 * k;
    final base = floor(x + w / 2) + drop * k;
    final y = base - h, sideW = w * .3;
    if (kind == 2) return _chalet(x, y, w, h, base);
    if (kind == 5) return _adobe(x, y, w, h, base);
    if (kind == 6) return _hut(x, y, w, h, base);
    if (kind == 7) return _cabin(x, y, w, h, base, at);
    if (kind == 8) return _roundHut(x, y, w, h, base);
    if (kind == 9) return yurt(x, y, w, h);
    if (kind == 10) return _canalHouse(x, y, w, h, base, at);
    if (kind > 2) {
      final pale = at * 100 % 3 < 1.5;
      block(
        x,
        base,
        w,
        h,
        pale ? wall : (.66, .4),
        pale ? (.78, .5) : (.58, .36),
        glass: .14,
      );
      if (kind == 4) {
        rect(x - k * .6, y - 1.2 * k, w + 1.2 * k, 1.6 * k, wall, ny: .14);
        chimney(x, y - k, w);
      } else {
        gable(x, y, w, (b.land.style == LandStyle.north ? 9 : 5) * k, (
          .25,
          .1,
        ));
      }
      rect(x - .5, base, w + 1, 1.5 * k, (.26, .1));
      return;
    }
    // Un filo oscuro la separa de lo que tiene detrás.
    rect(x - 1, y, w + 2, h, (.2, .07));
    rect(x, y, w, h, wall, nx: -.17, ny: .03);
    rect(x + w - sideW, y, sideW, h, (.78, .5), nx: .24, ny: .03);
    rect(x - .5, base, w + 1, 1.5 * k, (.26, .1));
    if (kind == 0) {
      // Azotea con pretil y chimenea.
      rect(x - k * .6, y - 1.2 * k, w + 1.2 * k, 1.6 * k, wall, ny: .14);
      rect(x, y + .8 * k, w, 1, (.56, .2));
      rect(x + w * .34 - 2.4 * k, y - 5 * k, 2.4 * k, 4 * k, (
        .74,
        .46,
      ), nx: -.16);
    } else {
      // Tejado a dos aguas, con hileras de tejas.
      final rh = 5.5 * k;
      for (var j = 0.0; j < rh; j++) {
        final inset = (1 - j / rh) * w * .3;
        for (var i = -1.5 * k + inset; i < w + 1.5 * k - inset; i++) {
          put(
            x + i,
            y - rh + j,
            // Liso y oscuro, con la cumbrera a la luz.
            j < 1 ? (.5, .26) : (.25, .1),
            nx: i > w - sideW ? .2 : -.13,
            ny: .1,
          );
        }
      }
      rect(x - 1.5 * k, y, w + 3 * k, 1, (.16, .06));
    }
    // Una ventana y una puerta, sin tocarse.
    window(x + w - sideW - 4 * k, y + 3 * k);
    rect(x + k, base - 5.4 * k, 2.6 * k, 5.4 * k, (.2, .09));
  }

  /// Ermita con cúpula y espadaña.
  void chapel(double x, double drop) {
    final base = floor(x) + (drop + 4) * k, w = 13 * k, h = 14 * k;
    final cx = x + w / 2;
    dome(cx, base - h, w * .42, 6.5 * k, (.4, .2), .3);
    rect(cx - .5, base - h - 10 * k, 1, 4 * k, (.12, .4));
    rect(cx - 1.5 * k, base - h - 8.6 * k, 3 * k, 1, (.12, .4));
    rect(x, base - h, w, h, wall, nx: -.17, ny: .03);
    rect(x + w * .7, base - h, w * .3, h, (.78, .5), nx: .24, ny: .03);
    rect(x - k, base - h, w + 2 * k, 1.4 * k, wall, ny: .14);
    // Puerta y óculo, centrados en la fachada.
    final fx = x + w * .35;
    disc(fx, base - 4 * k, 2.2 * k, 3 * k, (.14, .06));
    rect(fx - 2.2 * k, base - 4 * k, 4.4 * k, 4 * k, (.14, .06));
    b.surface = (dark: .2, nx: 0, ny: 0, lamp: kindle(x, base), lit: 1);
    b.disc(fx, base - h * .66, 1.7 * k, 1.7 * k, .2);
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

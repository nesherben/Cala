part of 'city_painter.dart';

/// Las ciudades con perfil propio de la tercera tanda. Todas se miran desde el agua: lo
/// redondo se arquea hacia arriba y lo que trepa por un monte encoge con la distancia.
extension MoreTowns on CityPainter {
  /// Suelo del muelle, donde se apoya lo que no tapan las casas.
  double get _ground => floor(.8 * b.span) + k;

  /// Cúpula de bulbo con su aguja: [r], de radio, sobre [y].
  void _onion(double cx, double y, double r, Shade lit, Shade dark) {
    final h = r * 2.5;
    for (var j = 0.0; j < h; j++) {
      final t = j / h;
      final half = t < .34
          ? r * .3 * math.pow(t / .34, 1.6)
          : r * (.3 + .7 * math.sin((t - .34) / .66 * math.pi * .72));
      for (var i = -half; i <= half; i++) {
        // Los gajos giran con la forma.
        final gore =
            r > 3 && (i / math.max(1, half) * 2.4 + t * 2).floor().isOdd;
        final c = i > half * .3 ? dark : lit;
        put(
          cx + i,
          y - h + j,
          gore && i <= half * .3 ? (.5, c.$2 * .7) : c,
          nx: i / math.max(1, half) * .2,
        );
      }
    }
    rect(cx, y - h - r * .7, 1, r * .7 + 1, (.26, .3));
  }

  /// Fila de [n] columnas claras sobre un fondo en sombra.
  void _columns(double x, double y, double w, double h, int n, Shade stone) {
    rect(x, y, w, h, (.26, .14));
    final step = w / n, wide = math.max(1.0, step * .5);
    for (var i = 0; i < n; i++) {
      final at = x + (i + .5) * step - wide / 2;
      rect(at, y, wide, h, stone);
      if (wide > 2) {
        rect(at + wide - 1, y, 1, h, (stone.$1 * .6, stone.$2 * .6));
      }
    }
  }

  /// Tejado oriental: se abre hacia abajo y levanta los picos. [bow] es cuánto se arquea
  /// el alero, para los redondos.
  void _eaves(
    double cx,
    double y,
    double half,
    double h,
    Shade c, {
    double bow = 0,
  }) {
    for (var i = -half; i <= half; i++) {
      final t = i / half;
      final lift = bow > 0
          ? bow * math.sqrt(1 - t * t)
          : math.pow(t.abs(), 4) * h * .4;
      for (var j = 0.0; j < h; j++) {
        final v = j / h;
        if (t.abs() > .42 + v * v * .58) continue;
        final lit = t > .25 ? .7 : 1.0;
        put(
          cx + i,
          y - h + j - lift,
          v > .82
              ? (c.$1 * 1.9 * lit, c.$2 * 1.8 * lit)
              : (c.$1 * lit, c.$2 * lit),
          nx: t * .16,
          ny: .1 - v * .08,
        );
      }
    }
  }

  /// Muralla almenada entre [from] y [to] del ancho, en píxeles.
  void _rampart(double from, double to, double base, double h, Shade c) {
    final tooth = math.max(1.0, 2 * k), gap = tooth * 2;
    for (var x = from.floorToDouble(); x < to; x++) {
      final up = (x - from) % gap < tooth ? tooth : 0;
      for (var y = base - h - up; y < base; y++) {
        final row = ((base - y) / (3 * k)).floor();
        final joint =
            k > .75 &&
            noise.at(((x + row % 2 * 3 * k) / (6 * k)).floor() * 7, row * 13) <
                .3;
        put(x, y, joint ? (c.$1 * .84, c.$2 * .86) : c, nx: -.04);
      }
    }
  }

  /// Casas que trepan por un monte: cuanto más arriba, más pequeñas. [rise] da el alto del
  /// monte en cada punto del ancho.
  void _climb(
    int seed,
    double from,
    double to,
    double Function(double) rise,
    Shade front,
    Shade side, {
    double roof = 4,
    Shade tiles = (.36, .16),
    int rows = 4,
    double thin = 0,
  }) {
    for (
      var x = (from * b.span).floor();
      x < math.min(b.width, to * b.span);
      x++
    ) {
      final top = hy - rise(x / b.span) * k;
      for (var y = top.floor(); y < hy; y++) {
        put(x, y, (.36, .16), nx: -.08, ny: .05);
      }
    }
    for (var row = rows; row >= 0; row--) {
      final r = SceneRandom(seed + row), far = 1 - row * .14;
      final part = row * (2 - .14 * row) / (rows * (2 - .14 * rows));
      final wide = (k < .75 ? 12.0 : 11.0) * far;
      for (
        var at = from + r.next() * .02;
        at < to;
        at += (wide + r.range(0, 2)) * k / b.span
      ) {
        final lift = rise(at) * part, tall = r.range(8, 13) * far;
        final tint = r.range(-.1, .06), skip = r.next() < thin * row / rows;
        final when = r.next();
        if (skip || (row > 0 && rise(at) < 6)) continue;
        final x = at * b.span,
            base = hy - (lift + 3) * k,
            top = base - tall * k;
        final fw = prism(
          x,
          base + 4 * k,
          (wide - .5) * k,
          (tall + 4) * k,
          (front.$1 + tint - row * .04, front.$2 + tint * .3),
          side,
          part: .7,
          rim: roof == 0,
        );
        if (roof > 0) {
          gable(x, top, (wide - .5) * k, roof * far * k, tiles, eaves: .3);
        }
        lampRect(
          x + fw * .4,
          top + 3 * far * k,
          math.max(1, 1.6 * far * k),
          math.max(1, 2.4 * far * k),
          .24,
          when,
        );
      }
    }
  }

  // Moscú.

  /// Muralla con torre de aguja, en la otra orilla.
  void _redWall() {
    final u = _scale(52);
    const brick = (.25, .22), dark = (.05, .12);
    _row(1147, 0, .46, (9, 15), (13, 21), (.62, .25), (.48, .18), roof: 2);
    _rampart(0, .455 * b.span, hy.toDouble(), 11 * u, brick);
    for (final (at, s) in const [(.37, .62), (.15, 1.0)]) {
      final cx = (at * b.span).roundToDouble(), v = u * s, base = hy.toDouble();
      prism(cx - 6 * v, base, 12 * v, 25 * v, brick, dark);
      rect(cx - 6.8 * v, base - 25 * v, 13.6 * v, math.max(1, 1.6 * v), (
        .84,
        .48,
      ));
      prism(cx - 4 * v, base - 25 * v, 8 * v, 8 * v, brick, dark);
      lampRect(cx - 2.6 * v, base - 31 * v, 2 * v, 4 * v, .9, .16);
      _peak(
        cx,
        base - 33 * v,
        4.4 * v,
        15 * v,
        lit: (.3, .2),
        dark: (.18, .11),
      );
      lampRect(cx - 1, base - 49 * v, 2, 2, .96, .12);
    }
  }

  /// Iglesia de bulbos, cada uno a su altura, en torno a una torre en punta.
  void _bulbs() {
    final u = _scale(76, share: 1), cx = (.81 * b.span).roundToDouble();
    final base = _ground;
    const wall = (.96, .64), side = (.5, .3), trim = (.25, .16);
    void tower(double dx, double tall, double r, int pattern) {
      final x = (cx + dx * u).roundToDouble();
      prism(
        x - r * .72 * u,
        base,
        r * 1.44 * u,
        tall * u,
        wall,
        side,
        part: .6,
      );
      // Cornisa y arquillos bajo el bulbo.
      rect(
        x - r * .86 * u,
        base - tall * u,
        r * 1.72 * u,
        math.max(1, 1.4 * u),
        trim,
      );
      rect(x - r * .72 * u, base - (tall - 9) * u, r * 1.44 * u, 1, trim);
      for (final d in const [-.42, .06]) {
        lampRect(
          x + d * r * u,
          base - (tall - 3) * u,
          math.max(1, 1.2 * u),
          4 * u,
          .05,
          .2,
        );
      }
      _swirl(x, base - tall * u, r * u, pattern);
    }

    tower(-11.5, 34, 5.6, 1);
    tower(12.5, 34, 5.6, 0);
    // La del centro, más alta: cuerpo en gradas, tejado en punta y un bulbo claro.
    prism(cx - 6 * u, base, 13 * u, 42 * u, wall, side, part: .6);
    for (final y in const [42.0, 30.0]) {
      rect(cx - 7 * u, base - y * u, 15 * u, math.max(1, 1.4 * u), trim);
    }
    for (var i = 0; i < 3; i++) {
      lampRect(
        cx + (i * 2.8 - 4.4) * u,
        base - 39 * u,
        math.max(1, 1.4 * u),
        6 * u,
        .05,
        .18,
      );
    }
    _peak(
      cx + .5 * u,
      base - 42 * u,
      6 * u,
      15 * u,
      lit: (.76, .36),
      dark: (.25, .16),
    );
    _swirl(cx + .5 * u, base - 55 * u, 3 * u, 3);
    tower(-21, 21, 6, 2);
    tower(22, 21, 6, 1);
    // El cuerpo bajo, con su galería de arcos y su tejado.
    prism(cx - 28 * u, base, 57 * u, 13 * u, wall, side, part: .84);
    rect(cx - 29 * u, base - 14.4 * u, 59 * u, math.max(1, 1.8 * u), trim);
    for (var i = 0; i < 8; i++) {
      _arch(cx + (i * 5.8 - 26) * u, base, 3.6 * u, 9 * u);
    }
  }

  /// Bulbo con su cruz: liso, a gajos, en espiral o claro.
  void _swirl(double cx, double y, double r, int pattern) {
    final h = r * 2.3;
    for (var j = 0.0; j < h; j++) {
      final t = j / h;
      final half = t < .36
          ? r * .34 * math.pow(t / .36, 1.5)
          : r * (.34 + .66 * math.sin((t - .36) / .64 * math.pi * .74));
      for (var i = -half.roundToDouble(); i <= half; i++) {
        final n = i / math.max(1, half);
        final band = switch (pattern) {
          1 => ((n + 1) * 2.2).floor().isOdd,
          2 => ((n + 1) * 1.6 + t * 3.4).floor().isOdd,
          _ => false,
        };
        final Shade lit = pattern == 3 || band ? (.96, .66) : (.25, .36);
        final Shade dark = pattern == 3 || band ? (.5, .26) : (.05, .14);
        put(cx + i, y - h + j, n > .3 ? dark : lit, nx: n * .1);
      }
    }
    rect(cx, y - h - r * .8, 1, r * .8 + 1, (.25, .4));
  }

  // Atenas.

  /// Templo de columnas en lo alto de una peña, con las casas blancas a sus pies.
  void _temple() {
    final u = _scale(62, share: .95), cx = (.77 * b.span).roundToDouble();
    final top = 34 * u;
    _hill(.99 * b.span, 40 * u, 26 * u, (.52, .22), seed: 60);
    // La peña, cortada a pico y llana por arriba.
    _hill(cx, 50 * u, 36 * u, (.38, .17), round: 5, seed: 25);
    rect(cx - 36 * u, hy - top - 2 * u, 72 * u, 3 * u, (.3, .14), ny: .08);
    final base = hy - top - 2 * u;
    const marble = (.99, .58);
    for (final (dx, h) in const [(22.0, 1.5), (20.8, 0.0)]) {
      rect(cx - dx * u, base - h * u - 1, dx * 2 * u, math.max(1, 1.5 * u), (
        .8,
        .46,
      ));
    }
    final foot = base - 1.5 * u;
    _columns(
      cx - 20 * u,
      foot - 13 * u,
      40 * u,
      13 * u,
      k < .75 ? 6 : 8,
      marble,
    );
    rect(cx - 21 * u, foot - 16 * u, 42 * u, 3 * u, marble);
    rect(cx - 21 * u, foot - 13.4 * u, 42 * u, 1, (.6, .32));
    rect(cx - 22 * u, foot - 16 * u, 44 * u, 1, (.56, .3));
    for (var j = 0.0; j < 6 * u; j++) {
      final half = (2 + j / (6 * u) * 20) * u;
      rect(cx - half, foot - 22 * u + j, half * 2, 1, marble);
    }
    lampRect(cx - 14 * u, foot - 1, 28 * u, 1, .8, .1);
    _climb(
      447,
      .46,
      1.02,
      (t) => 11.0 + 4 * math.sin(t * 9),
      (.96, .48),
      (.62, .26),
      roof: 2.4,
      tiles: (.5, .22),
      rows: 1,
    );
  }

  // Pekín.

  /// Montes con una muralla que los recorre de torre en torre.
  void _ridgeWall() {
    final u = _scale(44), end = .46 * b.span;
    _hill(.3 * b.span, .26 * b.span, 25 * u, (.6, .24), seed: 41);
    double crest(double x) {
      final t = x / b.span;
      final h = 17 + 9 * math.sin(t * 13 + .4) + 3 * math.sin(t * 29);
      return h * u * (1 - smoothstep(.36, .5, t) * .7);
    }

    for (var x = 0.0; x < end; x++) {
      final h = crest(x);
      for (var y = hy - h; y < hy; y++) {
        final g = gully(x, y, seed: 33);
        put(
          x,
          y,
          (.36 + g.cut * .22, .15 + g.cut * .08),
          nx: g.turn * 1.6,
          ny: .05,
        );
      }
    }
    // La muralla sube y baja con la cresta: almenas, paño claro y pie en sombra.
    final tooth = math.max(1.0, (1.6 * u).roundToDouble());
    final tall = math.max(2.0, (4.4 * u).roundToDouble());
    for (var x = 0.0; x < end; x++) {
      final y = (hy - crest(x)).roundToDouble();
      final up = x % (tooth * 2) < tooth ? tooth : 0;
      rect(x, y - tall - up, 1, tall + up, (.96, .4));
      rect(x, y - tall + tooth, 1, 1, (.6, .26));
      rect(x, y, 1, math.max(1, u), (.12, .07));
    }
    // Torres cuadradas, con almenas y dos troneras.
    for (final at in const [.09, .255, .39]) {
      final x = (at * b.span).roundToDouble(), y = hy - crest(x) + 2 * u;
      final w = math.max(5.0, (11 * u).roundToDouble()), h = 14 * u;
      final left = x - (w / 2).floor();
      final fw = prism(left, y, w, h, (.96, .42), (.5, .2), part: .7);
      final top = (y - h).roundToDouble();
      for (var i = 0.0; i < w; i++) {
        if (i % (tooth * 2) < tooth) {
          rect(left + i, top - tooth, 1, tooth, i < fw ? (.96, .42) : (.5, .2));
        }
      }
      rect(left, top + 1.6 * u, fw, 1, (.6, .26));
      final glass = math.max(1.0, (1.8 * u).roundToDouble());
      for (final part in k < .75 ? const [.5] : const [.27, .73]) {
        lampRect(
          left + (fw * part - glass / 2).roundToDouble(),
          top + 4 * u,
          glass,
          3 * u,
          .1,
          .3,
        );
      }
    }
  }

  /// Templo redondo de tres tejados sobre terrazas de mármol.
  void _roundTemple() {
    final u = _scale(62, share: 1), cx = (.79 * b.span).roundToDouble();
    final base = _ground;
    for (final (dx, size) in const [
      (-36.0, 15.0),
      (-30.0, 11.0),
      (35.0, 14.0),
    ]) {
      pine(cx + dx * u, size * u);
    }
    // Tres terrazas de mármol, cada una con su borde y su sombra.
    for (final (half, y) in const [(30.0, 0.0), (24.5, 3.6), (19.0, 7.2)]) {
      final top = (base - (y + 3.6) * u).roundToDouble();
      final foot = (base - y * u).roundToDouble();
      for (var i = -(half * u).roundToDouble(); i <= half * u; i++) {
        final dark = i > half * u * .5;
        rect(cx + i, top, 1, foot - top, dark ? (.5, .28) : (.76, .4));
        rect(
          cx + i,
          top,
          1,
          math.max(1, 1.2 * u),
          dark ? (.76, .4) : (.98, .5),
        );
      }
    }
    // La escalinata, en medio.
    final step = math.max(2.0, (4 * u).roundToDouble());
    final flight = (10.8 * u).roundToDouble();
    for (var j = 0.0; j < flight; j++) {
      rect(cx - step, base - flight + j, step * 2, 1, (
        j % 2 == 0 ? .98 : .76,
        .5,
      ));
    }
    // Tres cuerpos redondos, cada uno bajo un tejado ancho que vuela.
    for (final (half, wall, y, roof, h, tip) in const [
      (12.5, 8.0, 10.8, 21.0, 8.0, 10.0),
      (9.5, 4.5, 25.5, 16.5, 7.0, 7.0),
      (6.6, 4.0, 36.0, 12.0, 11.0, .6),
    ]) {
      final foot = (base - y * u).roundToDouble();
      final top = (foot - (wall + 1.5) * u).roundToDouble();
      final r = (half * u).roundToDouble();
      for (var i = -r; i <= r; i++) {
        final post = (math.asin(i / r) * 3.2 + 9.35) % 1 < .32;
        rect(cx + i, top, 1, foot - top, post ? (.98, .5) : (.2, .14));
        if (!post && y < 12) {
          lampRect(
            cx + i,
            foot - wall * .7 * u,
            1,
            math.max(1, wall * .5 * u),
            .1,
            .2,
          );
        }
      }
      _roundRoof(cx, foot - wall * u, roof * u, tip * u, h * u);
      // En los pequeños el alero tapa las luces: se quedan al pie.
      if (k < .75 && y < 12) {
        for (var i = 1 - r; i < r; i += 2) {
          lampRect(cx + i, foot - 1, 1, 1, .1, .2);
        }
      }
    }
    final ball = math.max(1.0, (1.4 * u).roundToDouble());
    rect(cx - ball, base - 54.5 * u, ball * 2, 3.4 * u, (.98, .6));
    rect(cx - ball / 2, base - 56.5 * u, ball, 2 * u, (.98, .6));
  }

  /// Tejado redondo que se abre hacia abajo, de [tip] a [half], con el alero combado y claro.
  void _roundRoof(double cx, double foot, double half, double tip, double h) {
    final r = half.roundToDouble(), base = foot.roundToDouble();
    final bow = math.max(1.0, 1.8 * k);
    for (var i = -r; i <= r; i++) {
      final v = i / r, sag = bow * math.sqrt(1 - v * v);
      // A qué altura empieza el tejado en esta columna.
      final out = ((i.abs() - tip) / (r - tip)).clamp(0.0, 1.0);
      final from = base - h * (1 - math.pow(out, .55));
      final to = (base + sag).roundToDouble();
      for (var y = from.roundToDouble(); y < to; y++) {
        // Las tejas bajan abriéndose desde la punta.
        final down = ((y - base + h) / h).clamp(0.0, 1.0);
        final wide = tip + (r - tip) * math.pow(down, 1.8);
        final rib = k > .75 && (i / math.max(1, wide) * 5 + 9.25) % 1 < .3;
        put(
          cx + i,
          y,
          v > .35 || i > wide * .4
              ? (.08, .08)
              : rib
              ? (.5, .3)
              : (.27, .17),
        );
      }
      rect(cx + i, to, 1, 1, v > .4 ? (.5, .28) : (.92, .44));
    }
  }

  // Ámsterdam.

  /// Molino de aspas y puentecillo de arco.
  void _mill() {
    final u = _scale(46), cx = (.15 * b.span).roundToDouble();
    _row(1275, .22, .46, (8, 11), (12, 18), (.7, .3), (.48, .2), roof: 3);
    rect(0, hy - 4 * k, .27 * b.span, 4 * k, (.4, .18), ny: .08);
    final base = hy - 3.0 * k;
    prism(cx - 9 * u, base, 18 * u, 8 * u, (.62, .32), (.34, .17));
    for (var j = 0.0; j < 21 * u; j++) {
      final t = j / (21 * u), half = (4 + t * 3.6) * u;
      rect(cx - half, base - 28 * u + j, half * 1.3, 1, (.46, .24), nx: -.08);
      rect(cx + half * .3, base - 28 * u + j, half * .7, 1, (.24, .13), nx: .1);
    }
    rect(cx - 9.4 * u, base - 9 * u, 18.8 * u, math.max(1, 1.2 * u), (
      .84,
      .46,
    ));
    dome(cx, base - 27 * u, 4.6 * u, 5 * u, (.26, .14), .2);
    lampRect(cx - 2 * u, base - 18 * u, 2 * u, 3 * u, .8, .2);
    // Las aspas: el palo y, a un lado, la vela de listones.
    final hub = base - 27 * u;
    for (var a = 0; a < 4; a++) {
      final c = math.cos(a * math.pi / 2 + .5),
          d = math.sin(a * math.pi / 2 + .5);
      for (var t = 2 * u; t < 18 * u; t += .5) {
        put(cx + c * t, hub + d * t, (.12, .12));
        if (t < 5 * u) continue;
        for (var q = 1.0; q < 3.6 * u; q += .5) {
          put(
            cx + c * t - d * q,
            hub + d * t + c * q,
            (t / (2 * u)).floor().isEven ? (.96, .5) : (.7, .34),
          );
        }
      }
    }
  }

  /// Casas estrechas de frontón escalonado y la torre de una iglesia.
  void _gables() {
    final u = _scale(72, share: 1), x = (.87 * b.span).roundToDouble();
    prism(x - 5 * u, hy.toDouble(), 11 * u, 48 * u, (.76, .5), (.5, .26));
    rect(x - 6 * u, hy - 48 * u, 13 * u, math.max(1, 1.6 * u), (.96, .5));
    prism(x - 3 * u, hy - 48 * u, 8 * u, 9 * u, (.96, .48), (.5, .24));
    lampRect(x - 1.4 * u, hy - 55 * u, 2 * u, 5 * u, .05, .15);
    _onion(x + u, hy - 57 * u, 3.6 * u, (.25, .24), (.05, .13));
    if (k >= .6) return;
    // En los formatos pequeños, la hilera va aquí, más sencilla.
    for (final (i, at) in const [.48, .57, .66, .75, .84, .93].indexed) {
      final w = (.082 * b.span).roundToDouble(),
          x = (at * b.span).roundToDouble();
      final h = (const [17, 21, 15, 20, 16, 19][i] * k).roundToDouble();
      final Shade c = i.isEven ? (.96, .5) : (.25, .2);
      rect(x, hy - h, w - 1, h, c);
      rect(x + 2, hy - h - 1, w - 5, 1, c);
      rect(x + w - 1, hy - h, 1, h, (.5, .14));
      panes(x, hy - h, w - 1, h, row: 6, column: 4, glass: .05, clear: 2);
    }
  }

  // Barcelona.

  /// Monte con un castillo bajo y los mástiles del puerto.
  void _harborHill() {
    final u = _scale(44), cx = (.16 * b.span).roundToDouble();
    _hill(.36 * b.span, 58 * u, 15 * u, (.6, .24), seed: 66);
    _hill(cx, 50 * u, 30 * u, (.4, .17), round: 1.9, seed: 14);
    // El castillo, bajo y ancho, sobre la cima.
    final top = hy - 27 * u;
    _rampart(cx - 15 * u, cx + 14 * u, top, 5 * u, (.3, .2));
    _rampart(cx - 4 * u, cx + 3 * u, top, 10 * u, (.38, .26));
    lampRect(cx - u, top - 7 * u, 1.4 * u, 2.4 * u, .2, .2);
    _row(1888, .27, .46, (9, 13), (9, 14), (.86, .4), (.54, .22), roof: 2);
    // Barcos amarrados, contra lo oscuro del monte.
    for (final (at, h) in const [
      (.05, 15.0),
      (.115, 19.0),
      (.185, 16.0),
      (.24, 13.0),
    ]) {
      final x = (at * b.span).roundToDouble();
      rect(x, hy - h * u, 1, h * u, (.98, .5));
      for (var j = 0.0; j < 2.6 * u; j++) {
        rect(x - (4 - j * .4) * u, hy - 2.6 * u + j, (8 - j * .8) * u, 1, (
          .98,
          .5,
        ));
      }
    }
  }

  /// Torres en aguja, llenas de huecos, sobre manzanas iguales de esquinas cortadas.
  void _needles() {
    final u = _scale(80, share: 1), cx = (.79 * b.span).roundToDouble();
    final base = _ground;
    const stone = (.96, .56), shade = (.5, .22);
    _row(1882, .465, 1, (15, 19), (19, 22), (.82, .38), (.52, .22), busy: .7);
    // Panzudas abajo y cada vez más finas, con rendijas a lo largo y un remate claro.
    void needle(double dx, double tall, double r) {
      final x = (cx + dx * u).roundToDouble(), h = tall * u;
      for (var j = 0.0; j < h; j++) {
        final t = j / h;
        final half = math.max(1.0, r * u * math.pow(t, .62)).roundToDouble();
        for (var i = -half; i <= half; i++) {
          final slot =
              half >= 2 &&
              t > .2 &&
              t < .72 &&
              (i == -1 || (half > 4 && i == -3)) &&
              (j / u) % 6 > 2.4;
          final y = base - h + j;
          slot
              ? lampRect(x + i, y, 1, 1, .18, .16 + t * .3, on: .85)
              : put(
                  x + i,
                  y,
                  i > half * .2
                      ? shade
                      : i == -half && half >= 3
                      ? (.76, .4)
                      : stone,
                );
        }
      }
      rect(
        x - 1.4 * u,
        base - h - u,
        math.max(1, 2.8 * u),
        math.max(1, 1.6 * u),
        (.99, .6),
      );
      rect(x, base - h - 4 * u, 1, 7 * u, (.99, .6));
    }

    // Detrás, la mayor; delante, las cuatro de la fachada, más altas las de en medio.
    needle(0, 78, 9);
    needle(-17, 52, 5);
    needle(17, 52, 5);
    needle(-7.4, 60, 5);
    needle(7.4, 60, 5);
    prism(cx - 23 * u, base, 46 * u, 17 * u, (.76, .38), shade, part: .8);
    for (final (dx, w, h) in const [
      (-15.0, 5.0, 24.0),
      (14.0, 5.0, 24.0),
      (0.0, 7.0, 32.0),
    ]) {
      for (var j = 0.0; j < h * u; j++) {
        final half = math.min(w, .6 + j / u * .42) * u;
        rect(cx + dx * u - half, base - h * u + j, half * 1.3, 1, (
          .8,
          .44,
        ), nx: -.06);
        rect(cx + dx * u + half * .3, base - h * u + j, half * .7, 1, (
          .46,
          .24,
        ), nx: .08);
      }
      _arch(cx + (dx - w * .5) * u, base, w * u, h * .42 * u);
      lampRect(
        cx + (dx - .8) * u,
        base - h * .6 * u,
        1.8 * u,
        2.4 * u,
        .16,
        .14,
      );
    }
  }

  // Berlín.

  /// Cúpulas de una catedral y manzanas bajas, en la otra orilla.
  void _greenDomes() {
    final u = _scale(46),
        cx = (.19 * b.span).roundToDouble(),
        base = hy.toDouble();
    // La torre de la esfera, al fondo.
    final mast = (.395 * b.span).roundToDouble();
    for (var j = 0.0; j < 58 * u; j++) {
      final half = math.max(
        1.0,
        ((.7 + j / (58 * u) * 1.9) * u).roundToDouble(),
      );
      rect(mast - half, base - 58 * u + j, half, 1, (.96, .74));
      rect(mast, base - 58 * u + j, half, 1, (.5, .5));
    }
    rect(mast, base - 78 * u, 1, 20 * u, (.25, .3));
    rect(mast - u, base - 69 * u, math.max(1, 2 * u), 9 * u, (.96, .5));
    dome(mast, base - 56 * u, 5.4 * u, 5.4 * u, (.25, .5), 0);
    rect(mast - 3 * u, base - 59 * u, 2 * u, math.max(1, 1.4 * u), (.76, .46));
    for (var i = -4.0; i <= 4; i += 2) {
      lampRect(
        mast + i * u,
        base - 56 * u,
        math.max(1, u),
        math.max(1, 1.4 * u),
        .05,
        .15,
      );
    }
    lampRect(mast, base - 78 * u, 1, 1, .96, .1);
    _row(1237, 0, .46, (10, 16), (11, 18), (.66, .28), (.48, .2), roof: 2);
    for (final (dx, r, y) in const [
      (-15.0, 4.4, 21.0),
      (15.0, 4.4, 21.0),
      (0.0, 9.6, 26.0),
    ]) {
      dome(cx + dx * u, base - y * u, r * u, r * 1.2 * u, (.36, .22), .24);
      rect(cx + (dx - r * .9) * u, base - y * u, r * 1.8 * u, y * .5 * u, (
        .8,
        .42,
      ), nx: -.04);
      rect(cx + (dx + r * .4) * u, base - y * u, r * .5 * u, y * .5 * u, (
        .46,
        .22,
      ));
      rect(cx + dx * u, base - (y + r * 1.2 + 4) * u, 1, 5 * u, (.3, .2));
      lampRect(cx + (dx - 1) * u, base - (y - 2) * u, 1.6 * u, 3 * u, .24, .2);
    }
    prism(cx - 20 * u, base, 40 * u, 15 * u, (.82, .42), (.44, .22), part: .8);
    for (var i = 0; i < 6; i++) {
      lampRect(
        cx + (i * 5 - 17.6) * u,
        base - 11 * u,
        2 * u,
        5 * u,
        .26,
        .16 + i * .07,
      );
    }
  }

  /// Puerta de columnas con un carro de caballos encima.
  void _columnGate() {
    _terraces(deep: true);
    final u = _scale(52, share: 1.05), cx = (.8 * b.span).roundToDouble();
    final base = _ground;
    const stone = (.96, .7);
    // Los pabellones de los lados, más atrás.
    for (final dx in const [-39.0, 25.0]) {
      prism(
        cx + dx * u,
        base,
        14 * u,
        17 * u,
        (.8, .42),
        (.46, .22),
        part: .76,
        rim: false,
      );
      gable(cx + dx * u, base - 17 * u, 14 * u, 4 * u, (.34, .16), eaves: .5);
      _columns(cx + (dx + 1) * u, base - 13 * u, 9 * u, 13 * u, 3, (.9, .5));
    }
    // El cuerpo entero en piedra, y en él cinco pasos con fondo.
    face(cx - 25 * u, base - 25 * u, 50 * u, 25 * u, stone, nx: -.05);
    face(cx + 25 * u, base - 25 * u, 4 * u, 25 * u, (.5, .28), nx: .05);
    for (var i = 0; i < 5; i++) {
      // El de en medio, algo más ancho.
      final wide = i == 2 ? 7.4 : 5.8;
      final x = cx + (i * 9.4 - 18.8) * u;
      _opening(x - wide / 2 * u, base, wide * u, 21 * u);
    }
    // Las columnas: a la luz por la izquierda, con estría, capitel y basa.
    for (var i = 0; i < 6; i++) {
      final x = (cx + (i * 9.4 - 25) * u).roundToDouble();
      final w = math.max(2.0, (3 * u).roundToDouble());
      for (var q = 0.0; q < w; q++) {
        final t = q / math.max(1, w - 1);
        rect(x + q, base - 22 * u, 1, 22 * u, (
          .98 - t * t * .42,
          .72 - t * .36,
        ));
      }
      rect(x - 1, base - 23 * u, w + 2, math.max(1, 1.4 * u), (.96, .74));
      rect(x - 1, base - 1.6 * u, w + 2, math.max(1, 1.6 * u), (.8, .44));
    }
    // Arquitrabe, cornisa que da sombra y ático con su relieve.
    rect(cx - 26 * u, base - 28 * u, 53 * u, 5 * u, stone);
    rect(cx + 24 * u, base - 28 * u, 5 * u, 5 * u, (.5, .3));
    _underShade(cx - 25 * u, base - 28 * u, 49 * u, 2.6 * u, stone);
    rect(cx - 28 * u, base - 29.4 * u, 57 * u, math.max(1, 1.6 * u), (
      .98,
      .74,
    ), ny: .1);
    face(cx - 21 * u, base - 35 * u, 39 * u, 6 * u, (.96, .56));
    face(cx + 18 * u, base - 35 * u, 4 * u, 6 * u, (.5, .26));
    for (var i = 0; i < 9; i++) {
      rect(
        cx + (i * 3.8 - 17) * u,
        base - 33 * u,
        math.max(1, 1.6 * u),
        2 * u,
        (.74, .4),
      );
    }
    rect(cx - 22 * u, base - 36 * u, 45 * u, math.max(1, 1.2 * u), (
      .98,
      .7,
    ), ny: .1);
    face(cx - 9 * u, base - 38.4 * u, 19 * u, 3 * u, (.9, .56));
    // El carro: cuatro caballos y quien los guía, en silueta.
    const bronze = (.05, .3);
    for (var i = 0; i < 4; i++) {
      // De frente: pecho, cuello, cabeza y dos patas.
      final x = (cx + (i * 4.4 - 9) * u).roundToDouble();
      rect(x, base - 42 * u, 3 * u, 3 * u, bronze);
      rect(x + u, base - 45.4 * u, math.max(1, 1.3 * u), 4 * u, bronze);
      rect(x, base - 45.4 * u, u, math.max(1, 1.2 * u), bronze);
      rect(x, base - 39.4 * u, 1, 2.4 * u, bronze);
      rect(x + 2 * u, base - 39.4 * u, 1, 2.4 * u, bronze);
    }
    // Quien los guía, detrás y más alto, con alas y estandarte.
    rect(cx - 2 * u, base - 51 * u, 2.4 * u, 7 * u, bronze);
    rect(cx - 5 * u, base - 50 * u, 8 * u, math.max(1, 1.4 * u), bronze);
    rect(cx + 3 * u, base - 56 * u, 1, 12 * u, bronze);
    rect(cx + 2 * u, base - 56 * u, 3 * u, math.max(1, 1.4 * u), bronze);
  }

  // Praga.

  /// Puente de piedra con estatuas y una torre en la cabeza.
  void _statueBridge() {
    final u = _scale(48), deck = hy - 9 * k;
    _hill(.1 * b.span, 80 * k, 15 * u, (.56, .22), seed: 82);
    _stoneBridge();
    // Se quitan las farolas de más: aquí mandan las figuras.
    for (var x = 5 * k; x < .32 * b.span; x += 14 * k) {
      rect(x, deck - 3.4 * k, 3 * k, 2.6 * k, (.6, .34));
      rect(x + .6 * k, deck - 8 * k, math.max(1, 1.6 * k), 5 * k, (.14, .2));
      rect(x + k, deck - 9.6 * k, 1, 2 * k, (.14, .2));
    }
    final cx = (.375 * b.span).roundToDouble(), base = hy.toDouble();
    prism(cx - 7 * u, base, 14 * u, 32 * u, (.4, .26), (.22, .13));
    for (final y in const [32.0, 22.0]) {
      rect(cx - 7.6 * u, base - y * u, 15.2 * u, math.max(1, 1.3 * u), (
        .66,
        .38,
      ));
    }
    lampRect(cx - 4 * u, base - 29 * u, 2 * u, 4.4 * u, .7, .2);
    lampRect(cx - .6 * u, base - 29 * u, 2 * u, 4.4 * u, .7, .25);
    _arch(cx - 4.6 * u, base - 7 * u, 6 * u, 12 * u);
    _peak(cx, base - 32 * u, 6.4 * u, 15 * u);
    for (final dx in const [-6.4, 6.4]) {
      _peak(cx + dx * u, base - 32 * u, 1.4 * u, 7 * u);
    }
  }

  /// Castillo largo en lo alto, con las agujas de su catedral.
  void _castleHill() {
    final u = _scale(84, share: 1), cx = (.78 * b.span).roundToDouble();
    final top = hy - 33 * u;
    for (final (dx, h, w) in const [
      (-10.0, 42.0, 4.6),
      (1.0, 42.0, 4.6),
      (18.0, 34.0, 3.8),
    ]) {
      prism(
        cx + (dx - w) * u,
        top,
        w * 2 * u,
        h * .56 * u,
        (.76, .32),
        (.5, .16),
      );
      lampRect(cx + (dx - 2.4) * u, top - h * .48 * u, 1.6 * u, 4 * u, .05, .2);
      _peak(cx + dx * u, top - h * .56 * u, w * u, h * .44 * u);
    }
    prism(cx - 10 * u, top, 30 * u, 13 * u, (.96, .36), (.5, .18), rim: false);
    gable(cx - 10 * u, top - 13 * u, 30 * u, 6 * u, (.24, .12), eaves: .3);
    double rise(double t) => smoothstep(.47, .62, t) * 34 * u / k;
    _climb(1348, .47, 1.02, rise, (.9, .42), (.52, .22), thin: .5, roof: 5);
    final long = 66 * u, x = cx - 31 * u;
    final fw = prism(
      x,
      top + 5 * u,
      long,
      13 * u,
      (.96, .5),
      (.56, .26),
      part: .86,
      rim: false,
    );
    gable(x, top - 8 * u, long, 4 * u, (.34, .16), eaves: .3, steep: .05);
    panes(
      x,
      top - 8 * u,
      fw,
      14 * u,
      row: 5,
      column: 4.4,
      glass: .3,
      busy: .7,
      clear: 2,
    );
  }

  // Madrid.

  /// La sierra, nevada y lejos, tras los tejados.
  void _sierra() {
    _grainy(_peaks);
    _row(1561, 0, .46, (10, 16), (9, 15), (.8, .36), (.54, .22), roof: 2);
  }

  void _peaks() {
    for (final (at, half, h, seed) in const [
      (.02, .2, 24.0, 1),
      (.36, .22, 21.0, 2),
      (.19, .24, 32.0, 3),
    ]) {
      cone(
        at * b.span + seed,
        half * b.span,
        math.min(_room * .34, h) * k,
        (.56, .24),
        blunt: 1.1,
        power: 1.1,
        snow: .62,
      );
    }
  }

  /// Puerta de cinco vanos y, detrás, la esquina de una gran avenida.
  void _archGate() {
    final u = _scale(64, share: .9) * (k < .75 ? .68 : .86);
    final corner = (.6 * b.span).roundToDouble();
    _row(
      1910,
      .465,
      1,
      (13, 19),
      (24, 32),
      (.8, .36),
      (.52, .22),
      roof: 2,
      busy: .7,
    );
    // El edificio de la esquina, redondeado: arcos abajo, columnas y la cúpula con su figura.
    final foot = floor(corner) + k;
    prism(corner - 11 * u, foot, 23 * u, 38 * u, (.96, .5), (.76, .28));
    for (final y in const [38.0, 27.0, 12.0]) {
      rect(corner - 12 * u, foot - y * u, 25 * u, math.max(1, 1.2 * u), (
        .25,
        .18,
      ));
    }
    for (var i = 0; i < 4; i++) {
      final x = corner + (i * 5.2 - 9.4) * u;
      _arch(x, foot, 3 * u, 9 * u);
      lampRect(x + .6 * u, foot - 23 * u, 1.8 * u, 7 * u, .05, kindle(x, 3));
      lampRect(x + .6 * u, foot - 35 * u, 1.8 * u, 5 * u, .05, kindle(x, 8));
    }
    dome(corner, foot - 49 * u, 7 * u, 8 * u, (.25, .17), .24);
    rect(corner - 7 * u, foot - 49 * u, 14 * u, 11 * u, (.25, .16));
    for (var i = 0; i < 4; i++) {
      final x = corner + (i * 4.2 - 7) * u;
      rect(x, foot - 48 * u, math.max(1, 1.6 * u), 9 * u, (
        i < 3 ? .96 : .5,
        .5,
      ));
    }
    rect(corner - 8 * u, foot - 49.4 * u, 16 * u, math.max(1, 1.4 * u), (
      .96,
      .54,
    ));
    // La figura, con las alas en alto.
    rect(corner, foot - 62 * u, math.max(1, 1.6 * u), 5 * u, (.96, .54));
    for (var i = 1; i <= 3; i++) {
      final y = foot - (59 + i * 1.6) * u, tall = math.max(1, 2.4 * u);
      rect(corner - i, y, 1, tall, (.96, .54));
      rect(corner + math.max(1, 1.6 * u).floor() + i - 1, y, 1, tall, (
        .96,
        .54,
      ));
    }

    final cx = (.82 * b.span).roundToDouble(),
        base = _ground,
        v = _scale(50, share: 1.05);
    const stone = (.96, .62), trim = (.98, .72), shade = (.5, .3);
    // El muro, grueso, y su costado.
    face(cx - 31 * v, base - 24 * v, 58 * v, 24 * v, stone, nx: -.05);
    face(cx + 27 * v, base - 24 * v, 5 * v, 24 * v, shade, nx: .05);
    // Cinco pasos: tres de arco y, en los extremos, dos adintelados y más bajos.
    for (final (dx, w, h) in const [
      (-25.4, 5.6, 12.0),
      (-14.4, 8.0, 18.6),
      (-2.0, 8.0, 18.6),
      (10.4, 8.0, 18.6),
      (21.4, 5.6, 12.0),
    ]) {
      final x = cx + (dx - w / 2) * v, side = w < 6;
      if (!side) {
        // La rosca del arco, un poco saliente, y su clave.
        disc(
          cx + dx * v,
          base - (h - w / 2) * v,
          (w / 2 + 1.2) * v,
          (w / 2 + 1.2) * v,
          (.76, .46),
        );
        rect(
          cx + (dx - .7) * v,
          base - (h + 1.8) * v,
          math.max(1, 1.6 * v),
          2 * v,
          trim,
        );
      }
      _opening(x, base, w * v, h * v, round: !side);
      if (side) {
        // Encima de los bajos, un recuadro en relieve.
        rect(x, base - 18.4 * v, w * v, 3.6 * v, (.76, .44));
        rect(x, base - 18.4 * v, w * v, 1, (.5, .3));
      }
    }
    // Pilastras entre los pasos, redondeadas.
    for (final dx in const [-30.0, -20.4, -8.6, 3.8, 16.2, 25.0]) {
      final x = (cx + dx * v).roundToDouble();
      final w = math.max(2.0, (1.9 * v).roundToDouble());
      for (var q = 0.0; q < w; q++) {
        rect(x + q, base - 22 * v, 1, 22 * v, (
          .98 - q / w * .5,
          .7 - q / w * .34,
        ));
      }
      rect(x - 1, base - 22.6 * v, w + 1, math.max(1, 1.2 * v), trim);
      rect(x - 1, base - 1.4 * v, w + 1, math.max(1, 1.4 * v), (.8, .44));
    }
    _underShade(cx - 31 * v, base - 24.6 * v, 58 * v, 2 * v, stone);
    rect(
      cx - 33 * v,
      base - 26.2 * v,
      66 * v,
      math.max(1, 1.8 * v),
      trim,
      ny: .1,
    );
    // El ático, con su frontón y las figuras de las esquinas.
    face(cx - 13 * v, base - 34 * v, 22 * v, 8 * v, stone);
    face(cx + 9 * v, base - 34 * v, 4 * v, 8 * v, shade);
    rect(cx - 9 * v, base - 32 * v, 14 * v, 4 * v, (.76, .44));
    rect(cx - 9 * v, base - 32 * v, 14 * v, 1, (.5, .3));
    rect(
      cx - 14 * v,
      base - 35 * v,
      28 * v,
      math.max(1, 1.4 * v),
      trim,
      ny: .1,
    );
    _peak(
      cx - 2 * v,
      base - 35 * v,
      11 * v,
      5 * v,
      lit: (.96, .56),
      dark: (.6, .34),
    );
    for (final dx in const [-28.0, -13.0, 13.0, 27.0]) {
      final y = base - (dx.abs() > 20 ? 26 : 35) * v;
      rect(cx + (dx - 1) * v, y - 3 * v, math.max(1, 2 * v), 3 * v, (.9, .56));
      rect(cx + dx * v, y - 4 * v, math.max(1, v), math.max(1, v), (.96, .6));
    }
  }

  // Lisboa.

  /// Torre de defensa metida en el agua, con su terraza almenada.
  void _riverTower() {
    final u = _scale(44),
        cx = (.17 * b.span).roundToDouble(),
        base = hy.toDouble();
    const stone = (.96, .5), side = (.5, .22), band = (.25, .16);
    _hill(.2 * b.span, 90 * k, 11 * u, (.42, .2), seed: 38);
    _row(1147, .3, .46, (8, 13), (8, 13), (.84, .38), (.54, .22), roof: 3);
    prism(cx - 7 * u, base, 15 * u, 30 * u, stone, side);
    _rampart(cx - 8 * u, cx + 9 * u, base - 29 * u, 3 * u, (.86, .46));
    prism(cx - 5 * u, base - 31 * u, 11 * u, 8 * u, stone, side);
    _rampart(cx - 5.6 * u, cx + 6.6 * u, base - 38 * u, 1.6 * u, (.86, .46));
    for (final (dx, y) in const [
      (-4.0, 26.0),
      (-.6, 26.0),
      (-2.4, 36.4),
      (-4.0, 18.0),
      (-.6, 18.0),
    ]) {
      lampRect(cx + dx * u, base - y * u, 1.8 * u, 4 * u, .22, .2);
    }
    rect(cx - 7 * u, base - 21 * u, 9.6 * u, math.max(1, 1.2 * u), (
      .66,
      .36,
    ), ny: .1);
    for (final (y, w) in const [(29.0, 8.0), (38.0, 5.6), (14.0, 7.0)]) {
      rect(cx - w * u, base - y * u, (w * 2 + 1) * u, 1, band);
    }
    // El baluarte, más ancho y bajo, hacia el río.
    prism(cx - 25 * u, base, 34 * u, 10 * u, stone, side, part: .84);
    _rampart(cx - 26 * u, cx + 9 * u, base - 9 * u, 2 * u, (.88, .48));
    for (final dx in const [-25.0, -9.0, 8.0]) {
      dome(cx + dx * u, base - 15 * u, 2 * u, 2.8 * u, (.4, .24), .2);
      rect(cx + (dx - 1.4) * u, base - 15 * u, 3 * u, 5 * u, stone);
    }
    rect(cx - 25 * u, base - 8.6 * u, 34 * u, 1, band);
    for (var i = 0; i < 4; i++) {
      lampRect(cx + (i * 6 - 21) * u, base - 6 * u, 1.6 * u, 2 * u, .2, .3);
    }
  }

  /// Colina de tejados con un castillo arriba.
  void _tiledHill() {
    final u = _scale(68, share: 1);
    double rise(double t) =>
        (9 +
            23 *
                math.pow(
                  math.sin(((t - .4) / .7).clamp(0.0, 1.0) * math.pi),
                  1.3,
                )) *
        u /
        k;
    final cx = .755 * b.span, top = hy - 35 * u;
    // El castillo: una muralla seguida y tres torres, a la luz por la izquierda.
    _rampart(cx - 25 * u, cx + 26 * u, top + 8 * u, 17 * u, (.76, .5));
    rect(cx - 25 * u, top - 7 * u, 51 * u, 1, (.25, .16));
    for (final (dx, h) in const [(-21.0, 25.0), (-2.0, 21.0), (19.0, 27.0)]) {
      _rampart(cx + (dx - 5) * u, cx + (dx + 2) * u, top + 8 * u, h * u, (
        .96,
        .6,
      ));
      _rampart(cx + (dx + 2) * u, cx + (dx + 6) * u, top + 8 * u, h * u, (
        .25,
        .3,
      ));
      lampRect(
        cx + (dx - 2) * u,
        top - (h - 15) * u,
        math.max(1, 1.6 * u),
        3 * u,
        .05,
        .25,
      );
    }
    _climb(
      1755,
      .46,
      1.02,
      rise,
      (.96, .46),
      (.5, .2),
      tiles: (.25, .1),
      roof: 4,
      rows: 2,
      thin: .7,
    );
  }

  // Hong Kong.

  /// Dónde va la barca propia. En el widget cuadrado, más a la izquierda: el velero la tapaba.
  double get _mooring =>
      ((k < .75 && b.width < b.height * 1.5 ? .1 : .2) * b.span)
          .roundToDouble();

  /// Junco de velas con varillas delante de los montes.
  void _junk() {
    final u = _scale(44), cx = _mooring;
    _hill(.02 * b.span, 60 * u, 27 * u, (.54, .22), seed: 9);
    _hill(.3 * b.span, 74 * u, 34 * u, (.6, .24), seed: 51);

    for (final (dx, w, h) in const [
      (13.0, 9.0, 20.0),
      (-15.0, 8.0, 19.0),
      (-1.0, 15.0, 32.0),
    ]) {
      rect(cx + dx * u, hy - (h + 7) * u, 1, (h + 4) * u, (.1, .08));
      for (var j = 0.0; j < h * u; j++) {
        final t = j / (h * u);
        final l = w * (.34 + .2 * t) * u,
            r = w * (.3 + .4 * math.sin(t * math.pi * .8 + .3)) * u;
        final rib = (t * 6) % 1 < .16;
        for (var i = -l; i <= r; i++) {
          put(
            cx + dx * u + i,
            hy - (h + 5) * u + j,
            rib
                ? (.2, .16)
                : (i > r * .45 ? .62 : .94, i > r * .45 ? .34 : .52),
            nx: i / r * .1,
          );
        }
      }
    }
    for (var i = -22 * u; i <= 21 * u; i++) {
      final t = i / (21 * u), lift = t * t * (t > 0 ? 4.4 : 2.6) * u;
      rect(cx + i, hy - 4.4 * u - lift, 1, 4.4 * u + lift * .6, (.12, .08));
      rect(cx + i, hy - 4.4 * u - lift, 1, 1, (.6, .32));
    }
    lampRect(cx + 17 * u, hy - 10 * u, 2 * u, 2.4 * u, .8, .12);
  }

  /// Torres finas y muy juntas al pie de un monte.
  void _slimTowers() {
    final small = k < .75, r = SceneRandom(1997);
    final fit = math.min(1.0, _room * (small ? .54 : .8) / 82);
    _hill(
      .68 * b.span,
      100 * k * fit,
      70 * k * fit,
      (.44, .18),
      round: 1.6,
      seed: 77,
    );
    for (final deep in const [true, false]) {
      for (var at = deep ? .465 : .485; at < 1;) {
        final w = r.range(deep ? 7 : 9, deep ? 10 : 13) * (small ? 1.5 : 1);
        final heart = 1 - ((at - .8).abs() * 3).clamp(0.0, 1.0);
        final h =
            (deep
                ? 27 + heart * 38 + r.range(-11, 12)
                : 19 + heart * 20 + r.range(-7, 13)) *
            fit;
        final x = (at * b.span).roundToDouble(),
            light = (deep ? .66 : .88) + r.range(-.1, .08);
        final fw = prism(
          x,
          hy.toDouble(),
          w * k,
          h * k,
          (light, deep ? .28 : .36),
          (light * .56, .17),
        );
        panes(
          x,
          hy - h * k,
          fw,
          h * k,
          row: deep ? 6 : 5,
          column: 3.4,
          glass: .44,
          busy: .5,
        );
        // Remates: plano, en cuña o con mástil.
        final crown = r.next();
        if (crown < .16) {
          for (var i = 0.0; i < fw; i++) {
            rect(x + i, hy - h * k - i * .8, 1, i * .8 + 1, (light, .32));
          }
        } else if (crown < .4) {
          rect(x + fw / 2, hy - (h + 7) * k, 1, 7 * k, (.22, .2));
          lampRect(x + fw / 2, hy - (h + 7) * k, 1, 1, .3, .1);
        }
        at += (w + (deep ? r.range(0, 3.4) : r.range(1, 6))) * k / b.span;
      }
    }
  }

  // Bangkok.

  /// Aguja de porcelana, por escalones, con cuatro pequeñas y un templo de tejados al lado.
  void _porcelain() {
    final u = _scale(76, share: 1), cx = (.82 * b.span).roundToDouble();
    final base = _ground;
    _row(1782, .465, 1, (10, 16), (14, 24), (.62, .26), (.48, .19), busy: .6);
    void prang(double dx, double tall, double foot) {
      final x = cx + dx * u, h = tall * u;
      for (var j = 0.0; j < h; j++) {
        final t = j / h;
        // Abajo, gradas; en medio, un cuello; arriba, la mazorca.
        final half =
            u *
            (t < .42
                ? foot *
                      .24 *
                      math.sqrt(math.sin(math.min(1, t / .3) * math.pi / 2))
                : foot *
                      (.26 +
                          .74 *
                              math.pow(
                                (((t - .42) / .58) * 7).floor() / 6.0,
                                1.25,
                              )));
        final ledge = t > .42
            ? ((t - .42) / .58 * 7) % 1 < .22
            : (j / (2.4 * u)).floor().isOdd;
        for (var i = -half; i <= half; i++) {
          final c = i > half * .3 ? (.46, .25) : (.86, .48);
          put(
            x + i,
            base - h + j,
            ledge ? (c.$1 * 1.14, c.$2 * 1.2) : (c.$1 * .84, c.$2 * .8),
            nx: i / math.max(1, half) * .18,
          );
        }
      }
      rect(x, base - h - 4 * u, 1, 5 * u, (.4, .3));
      lampRect(
        x - u * .7,
        base - h * .66,
        math.max(1, 1.4 * u),
        3 * u,
        .2,
        .16,
      );
    }

    prang(0, 66, 19);
    for (final dx in const [-21.0, 20.0]) {
      prang(dx, 34, 7);
    }
    final tx = (.6 * b.span).roundToDouble();
    prism(tx - 13 * u, base, 26 * u, 14 * u, (.96, .52), (.54, .26), part: .74);
    for (var i = 0; i < 4; i++) {
      lampRect(tx + (i * 4.6 - 11) * u, base - 11 * u, 1.8 * u, 6 * u, .24, .2);
    }
    for (final (half, y) in const [(18.0, 12.0), (14.0, 18.0), (9.0, 24.0)]) {
      _eaves(tx, base - y * u, half * u, 9 * u, (.36, .19));
    }
    rect(tx, base - 38 * u, 1, 6 * u, (.8, .46));
  }

  /// La otra orilla: palmeras, casas sobre pilotes y una barca larga.
  void _longBoat() {
    final u = _scale(40), s = math.max(.7, k);
    _far();
    for (final (at, w, h) in const [
      (.02, 17.0, 8.0),
      (.13, 14.0, 9.0),
      (.36, 15.0, 8.0),
    ]) {
      final x = at * b.span, base = hy - 3 * k;
      for (var i = 1.0; i < w; i += 5) {
        rect(x + i * u, base, 1, 3 * k, (.14, .08));
      }
      prism(
        x,
        base,
        w * u,
        h * u,
        (.62, .32),
        (.36, .17),
        part: .76,
        rim: false,
      );
      gable(x, base - h * u, w * u, 6 * u, (.26, .13));
      lampRect(x + 4 * u, base - 5 * u, 2 * u, 3 * u, .2, .2);
    }
    final cx = .265 * b.span;
    for (var i = -21 * s; i <= 21 * s; i++) {
      final t = i / (21 * s),
          lift = t < 0 ? math.pow(-t, 3) * 10 * s : t * t * 2 * s;
      rect(cx + i, hy - 3 * s - lift, 1, 2.8 * s, (.14, .1));
      rect(cx + i, hy - 3 * s - lift, 1, 1, (.8, .42));
    }
    rect(cx - 4 * s, hy - 10 * s, 18 * s, 1.6 * s, (.92, .5), ny: .1);
    for (final dx in const [-3.0, 4.0, 12.0]) {
      rect(cx + dx * s, hy - 9 * s, 1, 6 * s, (.16, .1));
    }
    lampRect(cx + 5 * s, hy - 8 * s, 1.6 * s, 1.6 * s, .8, .15);
  }

  // Kioto.

  /// Gran puerta de dos travesaños en la orilla, delante de los montes.
  void _waterGate() {
    final u = _scale(46), cx = (.2 * b.span).roundToDouble();
    _hill(.05 * b.span, 74 * u, 25 * u, (.6, .25), seed: 41);
    _hill(.36 * b.span, 72 * u, 20 * u, (.52, .21), seed: 64);
    rect(0, hy - 2 * k, .45 * b.span, 2 * k, (.5, .22), ny: .06);
    const red = (.24, .6), dark = (.12, .44);
    for (final dx in const [-13.0, 13.0]) {
      final lean = dx > 0 ? -1.0 : 1.0;
      for (var j = 0.0; j < 32 * u; j++) {
        final x = cx + (dx + lean * (1 - j / (32 * u)) * 1.6) * u;
        rect(x - 1.8 * u, hy - 32 * u + j, 2.4 * u, 1, red, nx: -.1);
        rect(x + .6 * u, hy - 32 * u + j, 1.4 * u, 1, dark, nx: .1);
      }
      rect(cx + (dx - 2.6) * u, hy - 4 * u, 5.4 * u, 4 * u, (.1, .08));
      lampRect(
        cx + (dx + (dx < 0 ? 4 : -5)) * u,
        hy - 3.4 * u,
        1.6 * u,
        2 * u,
        .8,
        .12,
      );
    }
    rect(cx - 17 * u, hy - 26 * u, 34 * u, math.max(1, 2.6 * u), red, ny: .06);
    rect(cx - 1.6 * u, hy - 32 * u, 3.4 * u, 6 * u, dark);
    for (var i = -22 * u; i <= 22 * u; i++) {
      final lift = math.pow((i / (22 * u)).abs(), 3) * 3.4 * u;
      rect(cx + i, hy - 36 * u - lift, 1, math.max(1, 1.8 * u), dark);
      rect(cx + i, hy - 34.4 * u - lift, 1, math.max(1, 2.4 * u), red, ny: .06);
    }
  }

  /// Pagoda entre los árboles de una ladera, y casas bajas de teja.
  void _woodedPagoda() {
    final u = _scale(80, share: 1);
    _hill(.95 * b.span, 74 * u, 50 * u, (.46, .19), round: 1.8, seed: 21);
    _hill(.66 * b.span, 56 * u, 34 * u, (.4, .17), round: 1.9, seed: 88);
    final r = SceneRandom(794);
    for (var i = 0; i < (k < .75 ? 26 : 54); i++) {
      final t = .5 + r.next() * .5;
      final up = (14 + 22 * smoothstep(.5, .75, t)) * u * (1 - r.next() * .6),
          size = r.range(3, 5) * u;
      dome(
        t * b.span,
        hy - up,
        size,
        size * .9,
        i % 3 == 0 ? (.62, .3) : (.34, .15),
        .24,
      );
    }
    final cx = (.79 * b.span).roundToDouble(), base = hy - 18 * u;
    for (var i = 0; i < 5; i++) {
      final half = (14 - i * 1.7) * u, y = base - i * 9 * u;
      rect(cx - half * .56, y - 9 * u, half * 1.12, 9 * u, (
        .92,
        .42,
      ), nx: -.08);
      rect(cx + half * .26, y - 9 * u, half * .3, 9 * u, (.5, .22), nx: .1);
      for (final dx in const [-.34, .02]) {
        lampRect(
          cx + half * dx,
          y - 6 * u,
          math.max(1, half * .18),
          3.4 * u,
          .2,
          .2,
        );
      }
      _eaves(cx, y - 6.4 * u, half * 1.12, 5.6 * u, (.17, .09));
    }
    rect(cx, base - 58 * u, math.max(1, 1.2 * u), 13 * u, (.24, .2));
    for (final y in const [55.0, 52.0, 49.0]) {
      rect(cx - 1.6 * u, base - y * u, 4 * u, 1, (.3, .24));
    }
    _row(
      1603,
      .465,
      1,
      (13, 18),
      (9, 12),
      (.82, .4),
      (.5, .22),
      roof: 5,
      busy: .8,
    );
  }

  // Jerusalén.

  /// Colina de olivos y cipreses, al otro lado.
  void _oliveHill() {
    final u = _scale(44), r = SceneRandom(1099);
    _hill(.2 * b.span, 86 * u, 25 * u, (.68, .28), round: 2.2, seed: 70);
    for (var i = 0; i < 26; i++) {
      final t = r.next() * .44;
      final d = (t - .2) * b.span / (86 * u),
          up = 25 * u * (1 - d * d) * (.2 + r.next() * .72);
      if (i % 5 == 0) {
        rect(t * b.span, hy - up - 7 * u, math.max(1, 1.8 * u), 8 * u, (
          .2,
          .1,
        ), nx: -.08);
      } else {
        dome(t * b.span, hy - up, 2.8 * u, 2.2 * u, (.38, .18), .22);
      }
    }
    final x = .23 * b.span, base = hy - 21 * u;
    prism(x - 5 * u, base, 11 * u, 8 * u, (.94, .48), (.56, .25));
    prism(x + 3 * u, base, 5 * u, 17 * u, (.94, .48), (.56, .25));
    _peak(x + 5.4 * u, base - 17 * u, 3 * u, 6 * u);
    lampRect(x + 4 * u, base - 14 * u, 1.4 * u, 3 * u, .2, .2);
  }

  /// Muralla de piedra clara y, por encima, una cúpula dorada sobre su octógono.
  void _goldenDome() {
    final u = _scale(66, share: 1), cx = (.8 * b.span).roundToDouble();
    _climb(
      1538,
      .465,
      1.02,
      (t) => (23 + 8 * smoothstep(.5, .75, t)) * u / k,
      (.96, .46),
      (.42, .2),
      roof: 0,
      rows: 3,
      thin: .35,
    );
    final base = hy - 21 * u;
    dome(cx, base - 20 * u, 13 * u, 15 * u, (.98, .72), .26);
    for (final dx in const [-.55, 0.0, .5]) {
      for (var t = 0.0; t < 1; t += .05) {
        put(cx + dx * 13 * u * math.sqrt(1 - t * t), base - (20 + 14 * t) * u, (
          .7,
          .48,
        ));
      }
    }
    rect(cx, base - 41 * u, 1, 6 * u, (.4, .3));
    rect(cx - 12 * u, base - 21 * u, 24 * u, 6 * u, (.4, .26));
    for (var i = 0; i < 6; i++) {
      lampRect(
        cx + (i * 4 - 11) * u,
        base - 20 * u,
        1.6 * u,
        3.6 * u,
        .26,
        .16,
      );
    }
    for (final (at, h) in const [
      (.52, 12.0),
      (.6, 15.0),
      (.635, 11.0),
      (.955, 14.0),
    ]) {
      for (var j = 0.0; j < h * u; j++) {
        final half =
            math.sin(math.pow(j / (h * u), .7) * math.pi * .86) * 2.2 * u + .3;
        rect(at * b.span - half, hy - (16 + h) * u + j, half * 2, 1, (
          .17,
          .08,
        ), nx: -.04);
      }
    }
    // El octógono: tres caras a la vista.
    for (final (from, wide, c) in const [
      (-20.0, 10.0, (.7, .36)),
      (-10.0, 20.0, (.94, .5)),
      (10.0, 10.0, (.46, .23)),
    ]) {
      rect(cx + from * u, base - 15 * u, wide * u, 17 * u, c, nx: from * .01);
      rect(cx + from * u, base - 15 * u, wide * u, math.max(1, 3 * u), (
        c.$1 * .56,
        c.$2 * .7,
      ));
      final n = wide > 12 ? 4 : 2;
      for (var i = 0; i < n; i++) {
        lampRect(
          cx + (from + (i + .5) * wide / n - 1) * u,
          base - 9 * u,
          2 * u,
          5 * u,
          .26,
          .2 + i * .06,
        );
      }
    }
    _rampart(.465 * b.span, b.width.toDouble(), hy.toDouble(), 17 * u, (
      .44,
      .24,
    ));
    final top = hy - 13 * u, r = SceneRandom(1535);
    for (var x = .7 * b.span; x < .93 * b.span; x += r.range(3, 6) * k) {
      final y = top + r.range(0, 7) * u;
      rect(x, y, math.max(2, 2.4 * k), 1, (.76, .32));
    }
    rect(.465 * b.span, top - 1.6 * u, b.width - .465 * b.span, 1, (.25, .15));
    // La puerta, entre dos torreones.
    for (final dx in const [-7.0, 7.0]) {
      final x = .83 * b.span + dx * u;
      _rampart(x - 3 * u, x + 3 * u, hy.toDouble(), 17 * u, (.76, .36));
      lampRect(x - .6 * u, hy - 14 * u, math.max(1, 1.2 * u), 3 * u, .05, .3);
    }
    rect(.83 * b.span - 4 * u, hy - 14 * u, 8 * u, 9 * u, (.25, .2));
    _opening(
      .83 * b.span - 2.6 * u,
      floor(.83 * b.span),
      5.2 * u,
      7 * u,
      round: true,
    );
    for (final at in const [.62, .97]) {
      _rampart(
        at * b.span - 6 * u,
        at * b.span + 6 * u,
        hy.toDouble(),
        24 * u,
        (.54, .3),
      );
      lampRect(
        at * b.span - u,
        hy - 20 * u,
        math.max(1, 1.4 * u),
        4 * u,
        .2,
        .3,
      );
    }
  }

  // Dubái.

  /// Barca de vela inclinada y proa larga, con dunas al fondo.
  void _dhow() {
    final u = _scale(44), cx = _mooring;
    for (var x = 0.0; x < .46 * b.span; x++) {
      final up = (7 + noise.soft(x * 2 / k, 60) * 8) * u;
      for (var y = hy - up; y < hy; y++) {
        put(x, y, (.86 - (y - hy + up) / up * .16, .34), ny: .06);
      }
    }
    for (final (dx, w, h) in const [(10.0, 15.0, 24.0), (-7.0, 21.0, 36.0)]) {
      rect(
        cx + dx * u,
        hy - (h * .8 + 4) * u,
        math.max(1, 1.1 * u),
        h * .8 * u,
        (.12, .1),
      );
      // Vela latina: una verga oblicua y el borde de abajo casi llano.
      for (var j = 0.0; j < h * u; j++) {
        final t = j / (h * u),
            l = (w * .5 - w * 1.02 * t) * u,
            r = (w * .5 + w * .06 * math.sin(t * math.pi)) * u;
        for (var i = l; i <= r; i++) {
          final g = (i - l) / math.max(1, r - l);
          put(
            cx + dx * u + i,
            hy - (h + 5) * u + j,
            g < .06
                ? (.2, .14)
                : g > .62
                ? (.72, .38)
                : (.98, .56),
            nx: g * .14 - .08,
          );
        }
      }
    }
    for (var i = -24 * u; i <= 21 * u; i++) {
      final t = i / (24 * u);
      final lift = (t < 0 ? math.pow(-t, 2.4) * 8 : math.pow(t, 2) * 5) * u;
      rect(cx + i, hy - 4 * u - lift, 1, 4 * u + lift * .5, (.14, .09));
      rect(cx + i, hy - 4 * u - lift, 1, 1, (.66, .36));
    }
  }

  /// Casas de adobe con torres de viento, y torres modernas a lo lejos.
  void _windTowers() {
    _towers(peak: 42);
    final u = _scale(56, share: 1), base = _ground;
    const adobe = (.94, .46), side = (.56, .25);
    void vent(double at, double tall, double w) {
      final x = (at * b.span).roundToDouble();
      final fw = prism(x, base, w * u, tall * u, adobe, side, part: .62);
      // Los respiraderos de arriba, en ranuras, y los palos que asoman.
      for (var i = 1.6; i < w * .62 - 1; i += 2.6) {
        rect(x + i * u, base - (tall - 2) * u, math.max(1, 1.3 * u), 11 * u, (
          .26,
          .14,
        ));
      }
      rect(x, base - (tall - 14) * u, w * u, 1, (.66, .34));
      for (final y in const [15.0, 5.0]) {
        rect(x - 1.6 * u, base - (tall - y) * u, w * u + 3 * u, 1, (.3, .16));
      }
      lampRect(x + fw * .4, base - tall * .34 * u, 2 * u, 3 * u, .24, .25);
    }

    final r = SceneRandom(1833);
    for (var at = .6; at < 1;) {
      final w = r.range(17, 23), h = r.range(13, 20), x = at * b.span;
      final fw = prism(
        x,
        base,
        w * u,
        h * u,
        (.86 + r.range(-.05, .06), .4),
        side,
        part: .74,
      );
      panes(
        x,
        base - h * u,
        fw,
        h * u,
        row: 7,
        column: 5,
        glass: .28,
        busy: .8,
      );
      at += w * u / b.span;
    }
    vent(.66, 35, 12);
    vent(.79, 43, 13);
    vent(.925, 34, 12);
  }

  // Ciudad del Cabo.

  /// El pico de al lado y los barcos del puerto.
  void _lionHill() {
    final u = _scale(50);
    _hill(.3 * b.span, 84 * u, 16 * u, (.56, .22), round: 2, seed: 35);
    cone(
      .17 * b.span,
      58 * u,
      38 * u,
      (.48, .2),
      blunt: 1.1,
      power: 1.3,
      snow: 2,
    );
    _row(1652, .06, .46, (8, 13), (6, 11), (.88, .4), (.58, .24), roof: 3);
  }

  /// Montaña de cumbre llana, con su mantel de nubes, sobre casas de colores.
  void _flatMountain() {
    _grainy(_tableland);
    final u = _scale(80, share: .95);
    _climb(
      1795,
      .465,
      1.02,
      (t) => (10 + 7 * smoothstep(.62, .85, t)) * u / k,
      (.76, .38),
      (.5, .2),
      rows: 1,
      thin: .4,
      tiles: (.25, .1),
      roof: 4,
    );
  }

  void _tableland() {
    final u = _scale(80, share: .95), cx = .8 * b.span, half = 62 * u;
    final from = math.max(0, (cx - half).floor());
    for (var x = from; x < b.width; x++) {
      final t = ((x - cx) / half).abs();
      final h =
          (1 - smoothstep(.62, 1, t) * .82) *
          (66 + noise.soft(x * 1.4 / k, 8) * 3) *
          u;
      for (var y = hy - h; y < hy; y++) {
        final down = (y - hy + h) / h,
            g = gully(x.toDouble(), y, seed: 120, wide: 4.6, long: .5);
        // Arriba, paredón a pico; abajo, falda verde.
        final cliff = down < .46 + g.cut * .3;
        put(
          x,
          y,
          cliff
              ? (.62 + g.cut * .55, .26 + g.cut * .2)
              : (.42 + g.cut * .16 + down * .1, .18 + g.cut * .06),
          nx: g.turn * (cliff ? 2.6 : 1.4),
          ny: cliff ? 0 : .06,
        );
      }
      // El mantel, que se derrama por el borde.
      final spill = noise.soft(x * 3 / k, 200), wide = smoothstep(.72, .5, t);
      if (wide > 0) {
        rect(
          x,
          hy - h - (1 + spill * 5) * u * wide,
          1,
          (1.6 + spill * 13) * u * wide,
          (.98, .5),
          ny: .1,
        );
        // Por debajo, en sombra y deshilachado, como las demás nubes.
        final low = (.4 + spill * 5) * u * wide;
        rect(x, hy - h + (.6 + spill * 8) * u * wide - low, 1, low, (.76, .34));
      }
    }
  }

  // Tokio.

  /// Torre de celosía, a franjas y con dos miradores, tras los edificios.
  void _latticeTower() {
    final u = _scale(76, share: .95) * (k < .75 ? .74 : 1);
    final cx = (.715 * b.span).roundToDouble();
    final base = floor(cx) + k, tall = 64 * u;
    for (var j = 0.0; j < tall; j++) {
      final t = j / tall, half = (1 + math.pow(t, 2.1) * 13) * u;
      final Shade c = t < .72 && ((1 - t) * 7).floor().isOdd
          ? (.96, .8)
          : (.25, .56);
      final leg = math.max(1.0, (1.1 + t * 2) * u), y = base - tall + j;
      if (half < 2.4 * u) {
        rect(cx - half, y, half * 2, 1, c);
        continue;
      }
      rect(cx - half, y, leg, 1, c);
      rect(cx + half - leg, y, leg, 1, c.$1 > .6 ? (.76, .56) : (.05, .36));
      // Los travesaños en aspa.
      final cross = ((j / (half * 1.5)) % 1 * 2 - 1) * (half - leg);
      rect(cx + cross, y, 1, 1, c);
      rect(cx - cross, y, 1, 1, c);
    }
    for (final (y, half, h) in const [(28.0, 7.0, 5.0), (51.0, 3.4, 3.4)]) {
      rect(cx - half * u, base - y * u, half * 2 * u, h * u, (.96, .5));
      rect(cx + half * .4 * u, base - y * u, half * .6 * u, h * u, (.5, .26));
      lampRect(
        cx - (half - 1) * u,
        base - (y - 1.2) * u,
        (half * 2 - 2) * u,
        math.max(1, 1.6 * u),
        .05,
        .12,
      );
    }
    rect(cx, base - tall - 8 * u, 1, 9 * u, (.25, .5));
    lampRect(cx, base - tall - 8 * u, 1, 2, .96, .1);
  }

  /// Tren bala por su viaducto, al pie del volcán.
  void _bulletTrain() {
    final s = math.max(.62, k), end = .46 * b.span;
    final deck = (hy - 11 * s).roundToDouble();
    for (var x = 5 * s; x < end; x += 19 * s) {
      rect(x, deck, 3 * s, hy - deck, (.76, .32));
      rect(x + 2 * s, deck, 1.4 * s, hy - deck, (.25, .12));
    }
    rect(0, deck, end, math.max(1, 2.4 * s), (.96, .42));
    rect(0, deck + 2.4 * s, end, 1, (.25, .12));
    // El morro, largo y afilado, hacia la ciudad.
    final top = deck - 6 * s, nose = .36 * b.span, long = 17 * s;
    rect(0, top, nose - long, 6 * s, (.96, .56));
    for (var i = 0.0; i < long; i++) {
      final fall = math.pow(i / long, 1.9) * 4.6 * s;
      rect(nose - long + i, top + fall, 1, 6 * s - fall, (.96, .56));
    }
    rect(0, deck - 1.8 * s, nose - 1.5 * s, math.max(1, .9 * s), (.25, .3));
    rect(0, top - 1, nose - long, 1, (.5, .3));
    for (var x = 2 * s; x < nose - long - 2 * s; x += 3.6 * s) {
      lampRect(
        x,
        top + 1.4 * s,
        math.max(1, 2 * s),
        math.max(1, 1.6 * s),
        .05,
        .1,
      );
    }
    lampRect(
      nose - long + 4 * s,
      top + 1.2 * s,
      5 * s,
      math.max(1, 1.5 * s),
      .05,
      .1,
    );
    for (var x = nose - long; x > 0; x -= 32 * s) {
      rect(x, top, 1, 6 * s, (.5, .26));
    }
  }
}

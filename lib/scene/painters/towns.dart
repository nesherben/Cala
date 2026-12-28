part of 'city_painter.dart';

/// Las ciudades con perfil propio de la segunda tanda. Todo se mide en [_scale]: así el
/// perfil es el mismo en la pantalla entera y en el widget más pequeño.
extension Towns on CityPainter {
  /// Medida de un edificio de alto [tall] para que quepa en el formato.
  double _scale(double tall, {double share = .8}) =>
      k * math.min(1, _room * (k < .75 ? share * .72 : share) / tall);

  /// Remate en punta: el lado de la izquierda a la luz.
  void _peak(
    double cx,
    double y,
    double half,
    double h, {
    Shade lit = (.25, .19),
    Shade dark = (.1, .1),
  }) {
    for (var j = 0.0; j < h; j++) {
      final w = math.max(.5, half * (j + 1) / h);
      rect(cx - w, y - h + j, w * 1.3, 1, lit, ny: .05);
      rect(cx + w * .3, y - h + j, w * .7, 1, dark);
    }
  }

  /// Monte de cima redonda, más de paredón cuanto mayor es [round].
  void _hill(
    double cx,
    double half,
    double h,
    Shade tone, {
    double round = 2,
    double seed = 0,
  }) => _grainy(() {
    final to = math.min(b.width, cx + half);
    for (var x = math.max(0, (cx - half).floor()); x < to; x++) {
      final t = (x - cx) / half;
      final rough = noise.soft(x * 4 / k, seed + 11) - .5;
      final up =
          h *
          math.pow(math.max(0, 1 - math.pow(t.abs(), round)), .8) *
          (1 + rough * .12);
      for (var y = (hy - up).floor(); y < hy; y++) {
        final g = gully(x.toDouble(), y.toDouble(), seed: seed);
        final shade = smoothstep(-.15, .5, t + g.cut * .35) * .16;
        put(
          x,
          y,
          (tone.$1 - shade + g.cut * .22, tone.$2 - shade * .45 + g.cut * .1),
          nx: t * .16 + g.turn * 1.6,
          ny: .06,
        );
      }
    }
  });

  /// Fila de casas seguidas, de [from] a [to] del ancho. Con [roof], tejado a dos aguas.
  void _row(
    int seed,
    double from,
    double to,
    (double, double) wide,
    (double, double) tall,
    Shade front,
    Shade side, {
    double roof = 0,
    double busy = .5,
  }) {
    final r = SceneRandom(seed), wider = k < .75 ? 1.3 : 1.0;
    for (var at = from; at < to;) {
      final w = r.range(wide.$1, wide.$2) * wider;
      final h = math.min(_room * .45, r.range(tall.$1, tall.$2));
      final tint = r.range(-.07, .07), x = at * b.span, y = hy - h * k;
      final fw = prism(
        x,
        hy.toDouble(),
        w * k,
        h * k,
        (front.$1 + tint, front.$2 + tint * .4),
        (side.$1 + tint, side.$2 + tint * .4),
        rim: roof == 0,
      );
      panes(
        x,
        y,
        fw,
        h * k,
        row: 7,
        glass: .34,
        busy: busy,
        clear: h < 16 ? 2.4 : 6,
      );
      if (roof > 0) gable(x, y, w * k, roof * k, (.34, .15), eaves: .4);
      at += w * k / b.span;
    }
    if (from < .4) {
      final left = from * b.span, wide = (to - from) * b.span;
      rect(left, hy - 2 * k, wide, 2 * k, (.34, .16));
      rect(left, hy - 2 * k, wide, 1, (.66, .32), ny: .08);
    }
  }

  /// Cable que cuelga entre dos torres y baja por fuera de ellas, con sus tirantes.
  void _cables(double l, double r, double up, double deck, Shade shade) {
    final top = hy - up, drop = deck - top - 2 * k;
    for (var x = 0.0; x < b.span * .47; x++) {
      final t = x / b.span;
      final c = t < l
          ? (l - t) / (r - l) * 1.5
          : t < r
          ? 1 - ((t * 2 - l - r) / (r - l)).abs()
          : (t - r) / (.5 - r);
      final u = c.clamp(0.0, 1.0), y = top + drop * u * (2 - u);
      put(x, y, shade);
      if (x.floor() % math.max(3, (4 * k).round()) == 0) {
        rect(x, y, 1, math.max(1, deck - y), (.46, .22));
      }
    }
  }

  // Londres.

  /// Puente de dos torres con pasarela en lo alto.
  void _towerBridge() {
    const l = .14, r = .345;
    final u = _scale(47), end = b.span * .47, deck = hy - 9 * k;
    const stone = (.46, .5), side = (.26, .3), trim = (.76, .64);
    // Las cadenas, de cada torre a la orilla.
    for (var x = 0.0; x < end; x++) {
      final t = x / b.span;
      final d = t < l
          ? (l - t) / l
          : t > r
          ? (t - r) / (.46 - r)
          : 2.0;
      if (d > 1) continue;
      final y = deck - (1 - d) * (1 - d) * 19 * u;
      rect(x, y, 1, math.max(1, 1.4 * u), (.2, .24));
      if (x.floor() % math.max(3, (5 * u).round()) == 0) {
        rect(x, y, 1, deck - y, (.42, .22));
      }
    }
    for (final (y, tall, c) in [
      (36.0, 2.6, trim),
      (33.4, 1.0, side),
      (30.0, 1.4, stone),
    ]) {
      rect(l * b.span, hy - y * u, (r - l) * b.span, math.max(1, tall * u), c);
    }
    for (final at in const [l, r]) {
      final x = (at * b.span).roundToDouble();
      rect(x - 8 * u, hy - 5 * u, 16 * u, 5 * u, (.4, .2), ny: .06);
      prism(x - 6 * u, hy.toDouble(), 12 * u, 38 * u, stone, side, part: .66);
      for (final y in const [38.0, 28.0, 17.0]) {
        rect(x - 6.6 * u, hy - y * u, 13.2 * u, math.max(1, 1.2 * u), trim);
      }
      for (final y in const [35.0, 25.0]) {
        lampRect(x - 3.4 * u, hy - y * u, 2 * u, 5 * u, .14, .2);
      }
      _peak(x, hy - 38 * u, 4.6 * u, 10 * u);
      for (final dx in const [-5.6, 5.6]) {
        rect(x + (dx - .9) * u, hy - 41 * u, 1.8 * u, 4 * u, stone);
        _peak(x + dx * u, hy - 41 * u, 1.2 * u, 4 * u);
      }
    }
    _deck(end, deck);
  }

  /// Un palacio largo de agujas y la torre del reloj.
  void _clockTower() {
    const pale = (.86, .56), side = (.42, .26), dark = (.2, .1);
    final u = _scale(80, share: 1), cx = (.89 * b.span).roundToDouble();
    final base = floor(cx) + k;
    // Una cúpula, a lo lejos.
    final far = (.6 * b.span).roundToDouble(), top = hy - 45 * u;
    dome(far, top, 8.5 * u, 10 * u, (.25, .2), .2);
    rect(far - 7.4 * u, top, 14.8 * u, 13 * u, (.76, .34));
    rect(far + 3 * u, top, 4.4 * u, 13 * u, (.5, .2));
    rect(far - 8.4 * u, top, 16.8 * u, math.max(1, 1.2 * u), (.96, .42));
    for (var i = 0; i < 4; i++) {
      rect(far + (i * 3.2 - 6) * u, top + 3 * u, 1, 6 * u, (.25, .14));
    }
    rect(far - 1.2 * u, top - 13.4 * u, math.max(2, 2.6 * u), 4 * u, (
      .96,
      .42,
    ));
    rect(far, top - 17 * u, 1, 4 * u, (.25, .2));

    final left = .67 * b.span, wide = cx - left, h = 31 * u;
    rect(left, base - h, wide, h, (.76, .36), nx: -.04);
    final step = math.max(4.0, 4 * u);
    for (var x = 0.0; x < wide; x += step) {
      rect(left + x, base - h, 1, h, (.96, .42));
      rect(left + x, base - h, step, math.max(1, 1.4 * u), (.25, .16));
      for (final y in k < .75 ? const [24.0] : const [27.0, 19.0]) {
        lampRect(
          left + x + 1.4 * u,
          base - y * u,
          math.max(1, 1.4 * u),
          4 * u,
          .3,
          .15 + noise.at(x.round() * 7, y.round()) * .7,
        );
      }
      if ((x / step).round().isEven) {
        _peak(left + x + u, base - h, 1.1 * u, 5 * u, lit: (.25, .26));
      }
    }

    prism(cx - 6 * u, base, 12 * u, 48 * u, pale, side);
    for (final dx in const [-4.2, -1.8, .4]) {
      rect(cx + dx * u, base - 45 * u, 1, 45 * u, (.6, .3));
    }
    prism(cx - 7 * u, base - 47 * u, 14 * u, 14 * u, pale, side);
    rect(cx - 7.6 * u, base - 47 * u, 15.2 * u, math.max(1, u), dark);
    final dial = cx - 2.5 * u, mid = base - 54 * u;
    final ring = math.max(2.0, 4.4 * u), face = math.max(1.5, 3.4 * u);
    disc(dial, mid, ring, ring, dark);
    b.surface = (dark: .5, nx: 0, ny: 0, lamp: .15, lit: 1);
    b.disc(dial, mid, face, face, .98);
    if (face > 2) {
      rect(dial, mid - 2.6 * u, 1, 3 * u, dark);
      rect(dial, mid, 2 * u, 1, dark);
    }
    _peak(cx, base - 61 * u, 7 * u, 7 * u);
    rect(cx - 3 * u, base - 70 * u, 6 * u, 4 * u, pale);
    lampRect(cx - 1.6 * u, base - 69.4 * u, 2 * u, 3 * u, .3, .2);
    _peak(cx, base - 69 * u, 3.6 * u, 11 * u);
  }

  // El Cairo.

  /// Tres pirámides sobre la arena, con sus hiladas de piedra.
  void _pyramids() => _grainy(_stones);

  void _stones() {
    final u = _scale(46), end = b.span * .47;
    for (final (at, half, h) in const [
      (.4, 19.0, 21.0),
      (.035, 27.0, 30.0),
      (.215, 38.0, 45.0),
    ]) {
      final cx = at * b.span;
      for (var j = 0.0; j < h * u; j++) {
        final t = j / (h * u), w = half * u * t;
        final row = (j / (2.4 * u)).floor(), y = hy - 3 * u - h * u + j;
        for (var i = -w; i <= w; i++) {
          final worn = noise.at((cx + i).round() * 3, row * 41);
          final course = row.isEven ? .05 : 0.0;
          i > w * .24
              ? put(cx + i, y, (.22 - course - worn * .05, .12), nx: .12)
              : put(cx + i, y, (
                  .56 - course * 1.8 - worn * .1,
                  .62 - course,
                ), nx: -.1);
        }
      }
    }
    for (var x = 0; x < end; x++) {
      final up = (3.5 + noise.soft(x * 2.2 / k, 9) * 4) * k;
      for (var y = (hy - up).floor(); y < hy; y++) {
        final down = y - (hy - up);
        put(x, y, down < 1 ? (.94, .44) : (.7, .27), ny: .08);
      }
    }
  }

  /// Casas de adobe, con una mezquita y sus alminares entre ellas.
  void _oldCairo() {
    _row(969, .47, 1, (12, 19), (22, 36), (.66, .27), (.44, .17), busy: .35);
    final u = _scale(64, share: .95), base = hy.toDouble();
    const pale = (.92, .48), side = (.52, .25);
    void minaret(double at, double tall) {
      final x = (at * b.span).roundToDouble();
      prism(x - 3 * u, base, 6 * u, tall * .62 * u, pale, side);
      prism(
        x - 2.2 * u,
        base - tall * .6 * u,
        4.4 * u,
        tall * .26 * u,
        pale,
        side,
      );
      for (final part in const [.6, .84]) {
        final wide = part < .7 ? 4.2 : 3.2;
        rect(
          x - wide * u,
          base - tall * part * u,
          wide * 2 * u,
          math.max(1, 1.6 * u),
          (.7, .36),
          ny: .1,
        );
      }
      dome(x, base - tall * .9 * u, 2.4 * u, 4 * u, (.5, .26), .3);
      rect(x, base - tall * u - 2 * u, 1, 4 * u, (.24, .16));
    }

    minaret(.6, 52);
    final cx = (.8 * b.span).roundToDouble();
    dome(cx, base - 38 * u, 13 * u, 16 * u, (.32, .17), .24);
    rect(cx, base - 59 * u, 1, 6 * u, (.24, .16));
    prism(cx - 13 * u, base, 26 * u, 39 * u, pale, side, part: .7);
    final wall = 18.2 * u, wx = cx - 13 * u;
    rect(wx - u, base - 39 * u, 28 * u, math.max(1, 1.6 * u), (.96, .56));
    rect(wx, base - 37.2 * u, wall, 1, (.25, .16));
    for (final dx in const [-10.6, -5.0, .6]) {
      lampRect(cx + dx * u, base - 34 * u, 2.6 * u, 5 * u, .05, .3);
    }
    rect(wx, base - 26 * u, wall, 1, (.76, .4));
    // El portal: un arco alto dentro de su marco.
    rect(cx - 9.4 * u, base - 23 * u, 11 * u, 23 * u, (.76, .42));
    rect(cx - 9.4 * u, base - 23 * u, 11 * u, 1, (.25, .16));
    _opening(cx - 7.4 * u, base, 7 * u, 19 * u, round: true);
    minaret(.91, 64);
  }

  // Roma.

  /// Gran cúpula al otro lado del puente.
  void _basilica() {
    final u = _scale(48), cx = (.3 * b.span).roundToDouble();
    final base = hy - 8.0 * k;
    const pale = (.8, .42), side = (.4, .2);
    _row(27, 0, .46, (9, 15), (10, 17), (.6, .24), (.46, .18), roof: 2);
    dome(cx, base - 22 * u, 10.5 * u, 14 * u, (.38, .24), .24);
    for (final dx in const [-6.0, -2.0, 2.0, 6.0]) {
      for (var t = 0.0; t < 1; t += .06) {
        // Los nervios se juntan arriba.
        final x = cx + dx * u * math.sqrt(1 - t * t);
        put(x, base - (22 + 13 * t) * u, (.2, .14));
      }
    }
    prism(cx - 9.5 * u, base, 19 * u, 23 * u, pale, side);
    for (var i = 0; i < 6; i++) {
      rect(cx + (i * 3.2 - 8.4) * u, base - 21 * u, 1, 6 * u, (.4, .2));
    }
    rect(cx - 2 * u, base - 39 * u, 4 * u, 4 * u, pale);
    rect(cx, base - 43 * u, 1, 4 * u, (.3, .2));
    prism(cx - 19 * u, base, 38 * u, 13 * u, pale, side, part: .8);
    for (var i = 0; i < 8; i++) {
      rect(cx + (i * 3.8 - 17) * u, base - 10 * u, 1, 8 * u, (.4, .2));
    }
  }

  /// Anfiteatro de tres pisos de arcos, con el muro de fuera roto por la derecha. Se mira
  /// desde el agua: lo más cercano, el centro, sube más, y las cornisas se arquean con ello.
  void _arena() {
    final small = k < .75;
    final u = _scale(54, share: .95), cx = (.79 * b.span).roundToDouble();
    final half = 38 * u, foot = hy - 9.0 * k;
    // El alto en que se apoya.
    for (var x = (cx - half - 9 * u).floor(); x < b.width; x++) {
      final up = smoothstep(cx - half - 9 * u, cx - half + 6 * u, x.toDouble());
      rect(x, foot - 2 * k * up, 1, hy - foot + 2 * k * up, (
        .34,
        .15,
      ), ny: .06);
    }
    for (var i = -half; i <= half; i++) {
      final t = i / half, bow = math.sqrt(math.max(0, 1 - t * t));
      final near = u * (1 + bow * .17);
      // La grada del fondo, más lejos y por eso más baja, asoma donde falta el muro.
      if (t > .1) {
        final far = 36 * u * (1 - bow * .07);
        rect(cx + i, foot - far, 1, far, (.44, .22));
        rect(cx + i, foot - far, 1, 1, (.6, .3));
      }
      final ragged = noise.at((i / (3 * u)).floor() * 13, 5) * 2.4;
      final high = t < .16
          ? 41.0
          : t < .34
          ? 33 - ragged
          : 25 - ragged * .5;
      final turn = math.asin(t.clamp(-1.0, 1.0)) * (small ? 3 : 5.6) + 40;
      final part = (turn % 1 - .5).abs();
      for (var j = 0.0; j < high * near; j++) {
        final up = j / near, y = foot - j, level = up % 11;
        final light = .94 - math.max(0, t + .1) * .38 - (1 - bow) * .18;
        // El remate de arriba no lleva arcos, solo ventanas sueltas.
        final open = up < 33
            ? part < (level > 6.4 ? .29 - (level - 6.4) * .11 : .29) &&
                  level > 1 &&
                  level < 9
            : part < .1 && level > 3 && level < 5.4;
        if (open) {
          // De noche, encendido por dentro.
          final lit = noise.at(turn.floor() * 7, (up / 11).floor() * 5);
          lampRect(cx + i, y, 1, 1, .2, .16 + lit * .2, on: .95);
        } else {
          put(
            cx + i,
            y,
            level < 1 ? (light * .66, .28) : (light, .48 - t * .1),
            nx: t * .16,
          );
        }
      }
    }
    umbrella(.5 * b.span, 27 * u / k, .5);
    umbrella(.565 * b.span, 33 * u / k, .58);
  }

  // San Francisco.

  /// Gran puente colgante de torres altas, sobre los montes de la bocana.
  void _greatBridge() {
    const l = .13, r = .375;
    final u = _scale(50), end = b.span * .47, deck = hy - 13 * u;
    _hill(.3 * b.span, 62 * k, 19 * u, (.62, .24), seed: 5);
    _hill(.02 * b.span, 46 * k, 26 * u, (.54, .21), seed: 30);
    const iron = (.24, .62), dark = (.12, .48);
    _cables(l, r, 47 * u, deck, (.2, .46));
    for (final at in const [l, r]) {
      final x = (at * b.span).roundToDouble();
      rect(x - 6 * u, hy - 3 * u, 12 * u, 3 * u, (.5, .26), ny: .05);
      // Cada pata adelgaza hacia arriba.
      for (final (dx, c) in const [(-4.6, iron), (1.6, dark)]) {
        rect(x + dx * u, hy - 48 * u, math.max(1, 2.4 * u), 48 * u, c);
        rect(x + (dx - .5) * u, hy - 28 * u, math.max(1, 3.4 * u), 28 * u, c);
      }
      for (final y in const [47.0, 38.0, 29.0, 20.0]) {
        rect(x - 4.6 * u, hy - y * u, 8 * u, math.max(1, 2 * u), iron);
      }
      lampRect(x - .5, hy - 50 * u, 1.4, 1.4, .3, .1);
    }
    rect(0, deck, end, math.max(1, 2 * u), iron, ny: .06);
    rect(0, deck + 2 * u, end, 1, dark);
    for (var x = 5 * u; x < end; x += 17 * u) {
      lampRect(x, deck - 1.4 * u, 1.3, 1.3, .3, .3);
    }
  }

  /// Casas de madera en fila que trepan por la cuesta.
  void _steepStreets() {
    _towers(peak: 48);
    // Sube sin parar y se sale por la derecha: así es una calle en cuesta y no un cerro.
    double rise(double t) =>
        math.pow(((t - .52) / .5).clamp(0.0, 1.0), 1.25) *
        math.min(54, _room * .42);
    for (var x = (.5 * b.span).floor(); x < b.width; x++) {
      final top = hy - rise(x / b.span) * k;
      for (var y = top.floor(); y < hy; y++) {
        put(x, y, (.36, .16), nx: -.08, ny: .05);
      }
    }
    // Cuanto más arriba, más lejos: casas más pequeñas, más juntas y más claras de sombra.
    for (var row = 2; row >= 0; row--) {
      final r = SceneRandom(1906 + row), far = 1 - row * .16;
      final wide = (k < .75 ? 13.0 : 12.5) * far;
      final up = row * (1 + far) / (2 * 1.68),
          before = (row - 1) * (2 - .16 * (row - 1)) / (2 * 1.68);
      for (var at = .5 + row * .009; at < 1.02; at += wide * k / b.span) {
        final lift = rise(at) * up, tint = r.range(-.12, .08);
        final tall = (12 + r.range(0, 3)) * far, x = at * b.span;
        // Donde no hay cuesta, las filas de atrás se amontonarían.
        if (row > 0 && lift - rise(at) * before < 9) continue;
        final base = hy - (lift + 4) * k, top = base - tall * k;
        final front = (.9 + tint - row * .05, .42 + tint * .3 - row * .02);
        final fw = prism(
          x,
          base + 6 * k,
          (wide - .6) * k,
          (tall + 6) * k,
          front,
          (.42 + row * .03, .2),
          part: .72,
          rim: false,
        );
        gable(x, top, (wide - .6) * k, 5 * far * k, (
          .28 + row * .03,
          .13,
        ), eaves: .2);
        if (row < 3) {
          panes(
            x,
            top,
            fw,
            tall * k,
            row: 6,
            column: 3.4,
            glass: .05,
            busy: .8,
            clear: 2,
          );
        } else {
          lampRect(
            x + fw * .4,
            top + 3 * k,
            1,
            math.max(1, 2 * k),
            .24,
            r.next(),
          );
        }
      }
    }
  }

  // Río de Janeiro.

  /// El peñón a la entrada de la bahía, con el cable que sube desde el de al lado.
  void _sugarPeak() {
    final u = _scale(50);
    _hill(.03 * b.span, 44 * k, 15 * u, (.6, .23), seed: 71);
    _hill(.42 * b.span, 40 * k, 12 * u, (.6, .23), seed: 12);
    _hill(.36 * b.span, 25 * u, 23 * u, (.42, .18), round: 2.2, seed: 44);
    final cx = .19 * b.span;
    _hill(cx, 29 * u, 48 * u, (.38, .17), round: 2.3, seed: 90);
    // El verde de la base.
    _hill(cx + 12 * u, 56 * u, 8 * u, (.24, .1), round: 4, seed: 7);
    final x0 = cx + 6 * u, y0 = hy - 47 * u;
    final x1 = .36 * b.span, y1 = hy - 23 * u;
    for (var t = 0.0; t <= 1; t += .5 / (x1 - x0)) {
      final sag = math.sin(t * math.pi) * 2 * u;
      put(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + sag, (.14, .3));
    }
    final x = (x0 + x1) / 2, y = (y0 + y1) / 2 + 2 * u;
    rect(x - 2 * u, y + u, 4.4 * u, math.max(2, 2.6 * u), (.16, .3));
    lampRect(x - u, y + 1.6 * u, 2 * u, 1, .8, .2);
  }

  /// Montes redondos y, a sus pies, los bloques blancos de la playa.
  void _bayFront() {
    final u = _scale(80);
    _hill(.88 * b.span, 58 * u, 76 * u, (.4, .17), round: 1.5, seed: 130);
    _hill(.63 * b.span, 46 * u, 52 * u, (.46, .19), round: 1.9, seed: 160);
    _hill(.76 * b.span, 60 * u, 32 * u, (.3, .13), seed: 190);
    _row(1565, .485, 1, (13, 20), (17, 31), (.92, .46), (.56, .24), busy: .7);
  }

  // Venecia.

  /// Iglesia de gran cúpula a la entrada del canal, y una góndola delante.
  void _lagoon() {
    final u = _scale(46), cx = (.12 * b.span).roundToDouble();
    const pale = (.99, .52), side = (.46, .22), lead = (.25, .24);
    _row(421, .27, .46, (9, 14), (9, 15), (.62, .25), (.46, .18), roof: 2);
    _row(422, 0, .05, (9, 12), (10, 15), (.66, .28), (.46, .18), roof: 2);
    final base = hy.toDouble();
    dome(cx + 16 * u, base - 20 * u, 5.5 * u, 7 * u, lead, .24);
    for (final dx in const [10.6, 21.0]) {
      rect(cx + dx * u, base - 27 * u, 2 * u, 16 * u, (.7, .34));
      _peak(cx + (dx + 1) * u, base - 27 * u, 1.4 * u, 4 * u);
    }
    prism(cx + 9 * u, base, 15 * u, 20 * u, (.8, .4), side);
    dome(cx, base - 24 * u, 11 * u, 13 * u, lead, .24);
    rect(cx - 1.6 * u, base - 41 * u, 3.2 * u, 5 * u, pale);
    dome(cx, base - 41 * u, 1.8 * u, 2.4 * u, lead, .2);
    rect(cx, base - 46 * u, 1, 3 * u, (.3, .2));
    prism(cx - 10 * u, base, 20 * u, 25 * u, pale, side);
    // Las volutas que sujetan el tambor.
    for (final dx in const [-11.0, 10.0]) {
      dome(cx + dx * u, base - 16 * u, 2.6 * u, 3 * u, pale, .3);
    }
    prism(cx - 15 * u, base, 30 * u, 15 * u, pale, side, part: .74);
    _peak(
      cx - 4 * u,
      base - 15 * u,
      8 * u,
      5 * u,
      lit: (.96, .5),
      dark: (.5, .24),
    );
    _arch(cx - 6.6 * u, base, 5.2 * u, 11 * u);
    for (final dx in const [-13.0, 2.6]) {
      _arch(cx + dx * u, base, 2.8 * u, 7 * u);
    }

    final gx = .312 * b.span, s = math.max(.7, k) * 1.1;
    for (final dx in const [-17.6, 15.4]) {
      for (var j = 0.0; j < 13 * s; j++) {
        final band = (j / (2.4 * s)).floor().isEven;
        rect(gx + dx * s, hy - j, math.max(1, 1.2 * s), 1, (
          band ? .16 : .92,
          band ? .08 : .5,
        ));
      }
    }
    for (var i = -15 * s; i <= 15 * s; i++) {
      final t = i / (15 * s), lift = math.pow(t.abs(), 4) * 4 * s;
      rect(gx + i, hy - 2.6 * s - lift, 1, 2.6 * s, (.06, .03));
    }
    rect(gx - 15.6 * s, hy - 9 * s, 1.4 * s, 4 * s, (.06, .03));
    // Quien rema, en la popa.
    rect(gx + 7 * s, hy - 11 * s, 2.2 * s, 8 * s, (.1, .06));
    rect(gx + 7 * s, hy - 13 * s, 2 * s, 2 * s, (.92, .5));
  }

  /// Palacios de ventanas en punta pegados al agua, y el campanario.
  void _palaces() {
    final u = _scale(78, share: 1), r = SceneRandom(1177), small = k < .75;
    final cx = (.865 * b.span).roundToDouble(), base = hy.toDouble();
    const brick = (.76, .36), shade = (.25, .15), white = (.94, .52);
    prism(cx - 6 * u, base, 12 * u, 52 * u, brick, shade);
    for (final dx in const [-6.0, -2.4, 1.0]) {
      rect(cx + dx * u, base - 52 * u, math.max(1, 1.2 * u), 52 * u, (.5, .26));
    }
    prism(cx - 6.8 * u, base - 51 * u, 13.6 * u, 10 * u, white, (.58, .28));
    for (final dx in const [-5.4, -2.2]) {
      lampRect(cx + dx * u, base - 59 * u, 2 * u, 6 * u, .16, .25);
    }
    prism(cx - 5.8 * u, base - 61 * u, 11.6 * u, 5 * u, brick, shade);
    _peak(
      cx,
      base - 66 * u,
      5.8 * u,
      12 * u,
      lit: (.25, .26),
      dark: (.05, .13),
    );

    for (var at = .47; at < 1;) {
      final w = r.range(15, 21) * (small ? 1.2 : 1);
      final h = math.min(_room * .42, r.range(23, 33));
      final tone = r.range(.66, .94), x = (at * b.span).roundToDouble();
      final top = (base - h * k).roundToDouble();
      final fw = prism(
        x,
        base,
        w * k,
        h * k,
        (tone, tone * .48),
        (tone * .56, tone * .25),
        part: .8,
        rim: false,
      );
      rect(x, top, w * k, math.max(1, 1.6 * k), (.34, .16), ny: .1);
      final gap = small ? 3.0 : 4.6 * k, tall = math.max(2.0, 4.6 * k);
      for (var y = top + 4 * k; y < base - 11 * k; y += 9 * k) {
        for (var i = 2 * k; i < fw - 2 * k; i += gap) {
          final when = .15 + noise.at((x + i).round() * 5, y.round()) * .9;
          lampRect(x + i, y + 1, math.max(1, 2 * k), tall - 1, .16, when);
          // La punta del arco.
          if (!small) lampRect(x + i + .5 * k, y, 1, 1, .16, when);
        }
        if (!small) rect(x + k, y + tall, fw - 2 * k, 1, (.98, .54), ny: .08);
      }
      at += w * k / b.span;
    }
  }

  // Estambul.

  /// La colina de enfrente, con su torre redonda de tejado en punta.
  void _hillTower() {
    final u = _scale(50), top = 17 * u, r = SceneRandom(1348);
    final cx = (.17 * b.span).roundToDouble();
    double crest(double x) =>
        top * math.sqrt(math.max(0, 1 - math.pow((x / b.span - .17) / .3, 2)));
    _hill(cx, .3 * b.span, top, (.46, .19), seed: 53);
    // Pocas casas y separadas, con el monte entre ellas; las de abajo, mayores.
    for (final (row, down) in const [.12, .62].indexed) {
      final s = (row == 0 ? .8 : 1) * k;
      for (
        var x = (row * 5 + 1) * k;
        x < .44 * b.span;
        x += r.range(10, 13) * k
      ) {
        final foot = hy - crest(x + 4 * s) * (1 - down) + 2 * k;
        final h = r.range(5.5, 8) * s, when = r.next();
        final Shade front = r.next() < .5 ? (.96, .4) : (.76, .32);
        if (foot > hy + k) continue;
        final low = math.min(foot, hy - 2.0 * k);
        final fw = prism(x, low, 9 * s, h, front, (.5, .19), rim: false);
        gable(x, low - h, 9 * s, 2.6 * s, (.25, .1), eaves: .4);
        lampRect(
          x + fw * .4,
          low - h + 2 * s,
          math.max(1, 1.6 * s),
          math.max(1, 2.4 * s),
          .05,
          when,
        );
      }
    }
    rect(0, hy - 2 * k, .455 * b.span, 2 * k, (.25, .16));
    final base = hy - top + 3 * u;
    const pale = (.7, .4), side = (.38, .2);
    prism(cx - 5 * u, base, 10 * u, 23 * u, pale, side, part: .58);
    prism(
      cx - 6 * u,
      base - 21 * u,
      12 * u,
      4 * u,
      (.84, .48),
      side,
      part: .58,
    );
    for (final dx in const [-4.4, -1.6]) {
      lampRect(cx + dx * u, base - 20 * u, 1.6 * u, 3 * u, .16, .2);
      lampRect(cx + dx * u, base - 24 * u, 1.6 * u, 2.4 * u, .16, .3);
    }
    prism(cx - 4.6 * u, base - 24 * u, 9.2 * u, 3 * u, pale, side, part: .58);
    _peak(cx, base - 27 * u, 6 * u, 11 * u);
    rect(cx, base - 40 * u, 1, 3 * u, (.2, .16));
  }

  /// Mezquita de cúpulas en cascada entre cuatro alminares.
  void _domes() {
    final u = _scale(80, share: 1.05), cx = (.765 * b.span).roundToDouble();
    // Sobre los tejados, que en los formatos pequeños no encogen con ella.
    final double base = hy - math.max(17 * u, 15 * k);
    const pale = (.88, .56), side = (.52, .28), lead = (.25, .42);
    void minaret(double dx, double tall) {
      final x = (cx + dx * u).roundToDouble();
      rect(x - 1.5 * u, base - tall * u, 2 * u, tall * u + 8 * u, (.92, .64));
      rect(x + .5 * u, base - tall * u, 1.4 * u, tall * u + 8 * u, side);
      for (final part in const [.55, .78]) {
        rect(
          x - 2.6 * u,
          base - tall * part * u,
          5.4 * u,
          math.max(1, 1.5 * u),
          (.6, .32),
          ny: .1,
        );
      }
      _peak(x + .2 * u, base - tall * u, 2.2 * u, 11 * u);
    }

    // En los formatos pequeños, dos y más bajos: que no tapen el sol ni la luna.
    final small = k < .75;
    if (!small) {
      minaret(-25, 48);
      minaret(25, 48);
    }
    dome(cx, base - 29 * u, 14 * u, 15 * u, lead, .24);
    rect(cx, base - 49 * u, 1, 6 * u, (.24, .2));
    rect(cx - 13 * u, base - 30 * u, 26 * u, 5 * u, pale, nx: -.05);
    for (var i = 0; i < 6; i++) {
      lampRect(
        cx + (i * 4.2 - 11.4) * u,
        base - 29 * u,
        1.4 * u,
        3 * u,
        .2,
        .2,
      );
    }
    for (final dx in const [-14.0, 14.0]) {
      dome(cx + dx * u, base - 18 * u, 9 * u, 9 * u, lead, .24);
    }
    prism(cx - 19 * u, base, 38 * u, 25 * u, pale, side, part: .74);
    // El gran arco de la fachada, con sus filas de ventanas.
    dome(cx - 5 * u, base - 13 * u, 9 * u, 10 * u, (.72, .36), 0);
    for (final (y, n) in const [(20.0, 2), (15.0, 4)]) {
      for (var i = 0; i < n; i++) {
        lampRect(
          cx - 5 * u + (i - (n - 1) / 2) * 4 * u,
          base - y * u,
          1.6 * u,
          3 * u,
          .2,
          .25,
        );
      }
    }
    for (final dx in const [-22.0, 22.0]) {
      dome(cx + dx * u, base - 11 * u, 4.6 * u, 5 * u, lead, .24);
    }
    prism(cx - 27 * u, base + 8 * u, 54 * u, 19 * u, pale, side, part: .76);
    for (var i = 0; i < 7; i++) {
      _arch(cx + (i * 5.6 - 25) * u, base + u, 3 * u, 7 * u);
    }
    for (final dx in const [-34.0, 34.0]) {
      minaret(dx, small ? 40 : 58);
    }
    _row(1453, .47, 1, (9, 15), k < .75 ? (9, 13) : (13, 20), (.72, .3), (
      .46,
      .18,
    ), roof: 3);
  }
}

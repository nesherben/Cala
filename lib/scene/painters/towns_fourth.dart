part of 'city_painter.dart';

/// Segunda mitad de las ciudades de la 1.24.
extension FourthTowns on CityPainter {
  /// Media cúpula apoyada en [base], de radio [r] y alto [h]: a la luz por la izquierda.
  void _cap(double cx, double base, double r, double h, Shade lit, Shade dark) {
    for (var j = 0.0; j < h; j++) {
      final t = 1 - j / h, half = r * math.sqrt(math.max(0, 1 - t * t));
      for (var i = -half; i <= half; i++) {
        final v = i / math.max(1, r);
        put(cx + i, base - h + j, v > .32 ? dark : lit, nx: v * .2, ny: .04);
      }
    }
  }

  // Lucerna.

  /// Puente de madera cubierto y torre de ocho lados en el agua, bajo los montes.
  void _roofedBridge() {
    _grainy(() {
      for (final (at, half, h) in const [
        (.36, .3, 32.0),
        (.1, .34, 48.0),
        (.98, .34, 38.0),
        (.68, .34, 44.0),
      ]) {
        cone(
          at * b.span,
          half * b.span,
          math.min(_room * .5, h) * k,
          (.5, .22),
          blunt: 1.1,
          power: 1,
          snow: .56,
        );
      }
    });
    _hill(.1 * b.span, .3 * b.span, 13 * k, (.34, .14), seed: 12);
    _hill(.4 * b.span, .24 * b.span, 10 * k, (.34, .14), seed: 30);
    final u = _scale(46), end = b.span * .47, deck = hy - 5.0 * k;
    // Los pilotes, la baranda y el tejado seguido.
    for (var x = 2 * k; x < end; x += 9 * k) {
      rect(x, deck, math.max(1, 1.6 * k), hy - deck, (.1, .07));
    }
    rect(0, deck - 4 * k, end, 5 * k, (.5, .24));
    rect(0, deck - 4 * k, end, 1, (.05, .05));
    rect(0, deck - 1.6 * k, end, math.max(1, 1.4 * k), (.96, .5));
    for (var x = 4 * k; x < end; x += 9 * k) {
      lampRect(x, deck - 3.4 * k, 1.4 * k, 1.4 * k, .1, .2);
    }
    for (var j = 0.0; j < 4.4 * k; j++) {
      rect(
        0,
        deck - 8.4 * k + j,
        end,
        1,
        j < 1
            ? (.5, .3)
            : ((j / math.max(1, k)).floor().isOdd ? (.14, .1) : (.25, .16)),
      );
    }
    final x = (.29 * b.span).roundToDouble(), base = hy + 1.0;
    prism(x - 7 * u, base, 14 * u, 25 * u, (.96, .52), (.5, .26), part: .62);
    rect(x - 7.6 * u, base - 25 * u, 15.4 * u, math.max(1, 1.6 * u), (.76, .4));
    for (final (dx, y) in const [(-4.4, 21.0), (.0, 21.0), (-2.4, 12.0)]) {
      lampRect(x + dx * u, base - y * u, 1.5 * u, 3 * u, .05, .16);
    }
    _peak(x, base - 26 * u, 8.6 * u, 14 * u, lit: (.25, .2));
  }

  /// Casco antiguo con dos agujas gemelas y una muralla de torres por la loma.
  void _twinSpires() {
    final u = _scale(66, share: 1), base = hy.toDouble();
    _hill(.8 * b.span, .4 * b.span, 23 * u, (.4, .17), round: 3, seed: 5);
    for (final (at, h) in const [(.54, 13.0), (.64, 16.0), (.965, 15.0)]) {
      final x = at * b.span, y = base - 17 * u;
      prism(x - 3 * u, y, 7 * u, h * u, (.96, .46), (.5, .22), rim: false);
      _peak(x + .5 * u, y - h * u, 4.4 * u, 6 * u);
      lampRect(x - 1.4 * u, y - (h - 3) * u, 1.4 * u, 2.6 * u, .05, .2);
    }
    _rampart(.5 * b.span, b.width.toDouble(), base - 14 * u, 7 * u, (.76, .34));
    _row(1386, .465, 1, (11, 15), (13, 19), (.94, .46), (.5, .22), roof: 4);
    final cx = (.83 * b.span).roundToDouble();
    prism(cx - 7 * u, base, 15 * u, 26 * u, (.96, .52), (.5, .26));
    gable(cx - 7 * u, base - 26 * u, 15 * u, 5 * u, (.25, .15), eaves: .2);
    for (final dx in const [-11.0, 5.0]) {
      prism(cx + dx * u, base, 7 * u, 36 * u, (.96, .56), (.5, .28));
      lampRect(cx + (dx + 1.6) * u, base - 32 * u, 1.8 * u, 4 * u, .05, .14);
      _peak(cx + (dx + 3.5) * u, base - 36 * u, 3.8 * u, 25 * u);
    }
  }

  // Agra.

  /// Fuerte de piedra oscura en el recodo del río, entre árboles.
  void _riverFort() {
    final u = _scale(46), base = hy.toDouble();
    _hill(.2 * b.span, .36 * b.span, 10 * u, (.36, .15), seed: 77);
    // El palacio, asomado por encima de la muralla.
    final hall = .13 * b.span;
    prism(hall, base - 10 * u, .16 * b.span, 14 * u, (.96, .5), (.25, .16));
    for (var i = 0; i < 4; i++) {
      _opening(
        hall + (2.4 + i * 5) * u,
        base - 13 * u,
        3.4 * u,
        7 * u,
        round: true,
      );
    }
    for (final at in const [.14, .21, .28]) {
      final x = (at * b.span).roundToDouble();
      _cap(x, base - 24 * u, 3.4 * u, 4.6 * u, (.98, .5), (.25, .18));
      rect(x, base - 31 * u, 1, 2.4 * u, (.25, .2));
    }
    // La muralla, de piedra oscura con el borde claro, y sus torreones redondos.
    _rampart(0, .43 * b.span, base, 14 * u, (.25, .16));
    rect(0, base - 13 * u, .43 * b.span, 1, (.76, .36));
    for (final at in const [.05, .175, .3, .42]) {
      final x = (at * b.span).roundToDouble(), r = (5 * u).roundToDouble();
      _rampart(x - r, x + r * .4, base, 19 * u, (.76, .42));
      _rampart(x + r * .4, x + r + 1, base, 19 * u, (.08, .07));
      rect(x - r, base - 17 * u, r * 1.4, 1, (.25, .16));
      lampRect(x - 2 * u, base - 13 * u, 1.5 * u, 3.4 * u, .05, .2);
    }
    _opening(.2375 * b.span - 3 * u, base, 6 * u, 9 * u, round: true);
  }

  /// Mausoleo blanco: gran cúpula de bulbo, portal en arco y cuatro torres exentas.
  void _whiteTomb() {
    final u = _scale(72, share: 1), cx = (.765 * b.span).roundToDouble();
    final base = _ground;
    const pale = (.98, .74), side = (.5, .32), soft = (.76, .46);
    // Las torres de atrás, algo más bajas y pálidas.
    for (final (dx, h, back) in const [
      (-34.0, 37.0, true),
      (34.0, 37.0, true),
      (-43.0, 44.0, false),
      (43.0, 44.0, false),
    ]) {
      final x = (cx + dx * u).roundToDouble(), c = back ? soft : pale;
      rect(x - 1.6 * u, base - h * u, 2.2 * u, h * u, c);
      rect(x + .6 * u, base - h * u, math.max(1, 1.3 * u), h * u, side);
      for (final p in const [.4, .7, 1.0]) {
        rect(x - 2.4 * u, base - h * p * u, 5 * u, math.max(1, 1.2 * u), soft);
      }
      _cap(x, base - (h + 1) * u, 2 * u, 3.4 * u, c, side);
    }
    // El tambor y la cúpula.
    // La cúpula, de bulbo: se ensancha un poco antes de cerrarse en punta.
    final high = 24 * u;
    for (var j = 0.0; j < high; j++) {
      final v = j / high;
      final half =
          13 *
          u *
          (v < .24
              ? math.pow(v / .24, 1.7) * .46
              : .46 + .54 * math.sin((v - .24) / .76 * math.pi * .68));
      for (var i = -half; i <= half; i++) {
        final w = i / (13 * u);
        put(
          cx + i,
          base - 34 * u - high + j,
          w > .42 ? side : (w > .2 ? soft : pale),
          nx: w * .18,
        );
      }
    }
    rect(cx, base - 64 * u, 1, 7 * u, (.25, .4));
    rect(cx - 8.4 * u, base - 36 * u, 12 * u, 8 * u, pale);
    rect(cx + 3.6 * u, base - 36 * u, 5 * u, 8 * u, side);
    for (final dx in const [-15.0, 15.0]) {
      rect(cx + (dx - 3) * u, base - 33 * u, 6 * u, 5 * u, soft);
      _cap(cx + dx * u, base - 33 * u, 3.8 * u, 5 * u, pale, side);
    }
    // El cuerpo, con las esquinas cortadas en sombra.
    face(cx - 24 * u, base - 28 * u, 6 * u, 25 * u, soft);
    face(cx - 18 * u, base - 28 * u, 36 * u, 25 * u, pale);
    face(cx + 18 * u, base - 28 * u, 6 * u, 25 * u, side);
    face(cx - 8 * u, base - 32 * u, 16 * u, 29 * u, pale);
    rect(cx + 8 * u, base - 32 * u, 1, 29 * u, side);
    _opening(cx - 5 * u, base - 3 * u, 10 * u, 23 * u, round: true);
    for (final dx in const [-15.6, 10.6]) {
      for (final y in const [3.0, 15.0]) {
        _opening(cx + dx * u, base - y * u, 5 * u, 9.4 * u, round: true);
      }
    }
    // El zócalo.
    rect(cx - 47 * u, base - 3 * u, 94 * u, 4 * u, (.96, .6));
    rect(cx - 47 * u, base - 1 * u, 94 * u, math.max(1, 1.4 * u), (.5, .3));
  }

  // Marrakech.

  /// Montes nevados sobre la muralla de tierra y el palmeral.
  void _atlas() {
    _grainy(() {
      for (final (at, half, h) in const [
        (.42, .3, 28.0),
        (.04, .3, 33.0),
        (.96, .36, 30.0),
        (.22, .3, 40.0),
        (.68, .36, 35.0),
      ]) {
        cone(
          at * b.span,
          half * b.span,
          math.min(_room * .44, h) * k,
          (.58, .26),
          blunt: 1.1,
          power: 1.05,
          snow: .5,
        );
      }
    });
    final u = _scale(44), base = hy.toDouble();
    // La muralla, un tono más oscura que las casas y con las torres a la luz.
    _hill(.2 * b.span, .4 * b.span, 17 * u, (.36, .15), round: 4, seed: 23);
    _rampart(0, .46 * b.span, base, 12 * u, (.5, .28));
    rect(0, base - 11 * u, .46 * b.span, 1, (.96, .46));
    rect(0, base - 2 * u, .46 * b.span, 2 * u, (.25, .15));
    for (final at in const [.03, .16, .29, .42]) {
      final x = (at * b.span).roundToDouble();
      _rampart(x - 5 * u, x + 2 * u, base, 18 * u, (.96, .46));
      _rampart(x + 2 * u, x + 5 * u, base, 18 * u, (.25, .16));
      rect(x - 5 * u, base - 15 * u, 7 * u, 1, (.5, .26));
      lampRect(x - 2.4 * u, base - 12 * u, 1.5 * u, 3 * u, .05, .2);
    }
    _opening(.225 * b.span - 3 * u, base, 6 * u, 9 * u, round: true);
    for (final (at, h) in const [(.09, 21.0), (.12, 17.0), (.35, 22.0)]) {
      palm(at * b.span, h * u);
    }
  }

  /// Torre cuadrada con red de arcos, linterna y tres bolas.
  void _squareMinaret() {
    final u = _scale(72, share: 1), cx = (.83 * b.span).roundToDouble();
    _row(1070, .465, 1, (12, 17), (13, 19), (.8, .4), (.5, .24));
    final base = _ground;
    const clay = (.96, .56), side = (.5, .3);
    prism(
      cx - 27 * u,
      base,
      48 * u,
      15 * u,
      (.76, .42),
      side,
      part: .92,
      rim: false,
    );
    for (var i = 0; i < 6; i++) {
      _opening(cx + (i * 7.4 - 25) * u, base, 4 * u, 9 * u, round: true);
    }
    prism(
      cx - 8.5 * u,
      base,
      17 * u,
      45 * u,
      clay,
      side,
      part: .68,
      rim: false,
    );
    for (final (y, n) in const [(35.0, 2), (24.0, 1), (14.0, 2)]) {
      for (var i = 0; i < n; i++) {
        final x = cx + (n == 1 ? -4.4 : -6.6 + i * 5) * u;
        lampRect(x, base - y * u, 2.4 * u, 5.4 * u, .05, .15);
        rect(x - u, base - (y + 1.4) * u, 4.4 * u, 1, (.76, .4));
      }
    }
    rect(cx - 8.5 * u, base - 43 * u, 11.6 * u, 3.4 * u, (.5, .4));
    for (var i = 0.0; i < 11; i += 2) {
      rect(cx + (i - 8) * u, base - 42 * u, math.max(1, u), 1.4 * u, (.96, .6));
    }
    _rampart(cx - 9 * u, cx + 3 * u, base - 45 * u, 2 * u, clay);
    _rampart(cx + 3 * u, cx + 9 * u, base - 45 * u, 2 * u, side);
    prism(cx - 4 * u, base - 46 * u, 8 * u, 11 * u, clay, side, part: .66);
    lampRect(cx - 2 * u, base - 54 * u, 2 * u, 5 * u, .05, .12);
    _cap(cx, base - 57 * u, 3.6 * u, 5 * u, (.96, .6), side);
    rect(cx, base - 69 * u, 1, 8 * u, (.2, .3));
    for (final (y, r) in const [(63.0, 1.5), (66.0, 1.1)]) {
      disc(cx, base - y * u, r * u, r * u, (.2, .4));
    }
  }

  // Ciudad de México.

  /// Dos volcanes nevados, uno en punta y otro tendido, tras las azoteas.
  void _twoVolcanoes() {
    _grainy(() {
      cone(
        .36 * b.span,
        .25 * b.span,
        math.min(_room * .42, 34) * k,
        (.52, .24),
        blunt: 1.5,
        power: 1.2,
        snow: .5,
      );
      cone(
        .15 * b.span,
        .27 * b.span,
        math.min(_room * .52, 50) * k,
        (.5, .23),
        blunt: 1.12,
        power: 1.3,
        crater: 2,
        snow: .54,
      );
    });
    _row(1325, 0, .46, (9, 14), (8, 13), (.9, .44), (.6, .24));
  }

  /// Catedral de dos torres con remate de campana, cúpula y portada.
  void _twinBells() {
    final u = _scale(60, share: 1), cx = (.8 * b.span).roundToDouble();
    _row(1521, .465, 1, (12, 17), (18, 26), (.62, .28), (.46, .2));
    final base = _ground;
    const pale = (.96, .58), side = (.5, .28);
    _cap(cx + 2 * u, base - 34 * u, 8 * u, 10 * u, (.3, .28), (.1, .16));
    rect(cx - 5 * u, base - 36 * u, 14 * u, 6 * u, (.76, .42));
    rect(cx + 1 * u, base - 49 * u, 2.4 * u, 5 * u, pale);
    prism(cx - 16 * u, base, 32 * u, 27 * u, pale, side, part: .94, rim: false);
    gable(cx - 7 * u, base - 27 * u, 14 * u, 5 * u, (.76, .22), eaves: .2);
    for (final dx in const [-23.0, 11.0]) {
      final x = cx + dx * u;
      prism(x, base, 13 * u, 32 * u, pale, side, part: .7);
      rect(x - u, base - 32 * u, 15 * u, math.max(1, 1.6 * u), (.98, .7));
      prism(x + u, base - 32 * u, 11 * u, 11 * u, pale, side, part: .7);
      for (final i in const [2.4, 5.8]) {
        lampRect(x + i * u, base - 40 * u, 2 * u, 6 * u, .05, .13);
      }
      rect(x, base - 43 * u, 13 * u, math.max(1, 1.2 * u), (.76, .44));
      _cap(x + 6.4 * u, base - 44 * u, 5 * u, 8 * u, (.96, .6), side);
      rect(x + 6.4 * u, base - 56 * u, 1, 5 * u, (.1, .2));
      lampRect(x + 3 * u, base - 24 * u, 2.4 * u, 5 * u, .05, .2);
    }
    for (final (dx, w, h) in const [
      (-8.6, 4.0, 10.0),
      (-2.6, 5.4, 14.0),
      (4.6, 4.0, 10.0),
    ]) {
      _opening(cx + dx * u, base, w * u, h * u, round: true);
    }
    lampRect(cx - 1.6 * u, base - 23 * u, 3.4 * u, 4 * u, .05, .16);
    rect(cx - 16 * u, base - 17 * u, 27 * u, 1, (.76, .4));
  }

  // Sídney.

  /// Gran arco de hierro sobre la bahía, entre pilares de piedra.
  void _ironArch() {
    final u = _scale(50), end = b.span * .47, deck = hy - 11.0 * k;
    _hill(.2 * b.span, .4 * b.span, 9 * k, (.48, .2), seed: 88);
    const l = .085, r = .375;
    final from = l * b.span, to = r * b.span;
    double arch(double t, double high) => (1 - math.pow(t * 2 - 1, 2)) * high;
    for (var x = from.floorToDouble(); x < to; x++) {
      final t = (x - from) / (to - from);
      final low = deck + 5 * k - arch(t, 26 * u),
          high = deck - 6 * u - arch(t, 23 * u);
      rect(x, high, 1, math.max(1, 1.8 * u), (.05, .56));
      rect(x, low, 1, math.max(1, 1.6 * u), (.1, .26));
      if ((x - from).floor() % math.max(3, (5 * u).round()) == 0) {
        rect(x, high, 1, math.max(1, low - high), (.2, .22));
        if (low < deck) rect(x, low, 1, deck - low, (.4, .2));
      }
    }
    rect(0, deck, end, math.max(2, 2.4 * k), (.1, .16));
    rect(0, deck, end, 1, (.5, .34));
    for (final at in const [l, r]) {
      final x = (at * b.span).roundToDouble();
      prism(x - 6 * u, hy.toDouble(), 5.6 * u, 27 * u, (.96, .54), (.5, .28));
      prism(x + 1 * u, hy.toDouble(), 5.6 * u, 27 * u, (.96, .54), (.5, .28));
      rect(x - 6.6 * u, hy - 4 * u, 14 * u, 4 * u, (.5, .28));
    }
    lampRect((from + to) / 2, deck - 32 * u, 1.4, 1.4, .3, .15);
  }

  /// Velas blancas que asoman por detrás de los árboles, y torres bajas del centro.
  void _halfSails() {
    final u = _scale(56, share: 1), base = hy.toDouble();
    _row(1788, .72, 1, (10, 15), (24, 42), (.76, .34), (.5, .22));
    // Cada vela: borde recto a la derecha y lomo curvo; de la mitad para abajo, la arboleda.
    for (final (at, w, h) in const [
      (.7, 19.0, 33.0),
      (.635, 24.0, 43.0),
      (.55, 21.0, 36.0),
    ]) {
      final x = at * b.span;
      for (var j = 0.0; j < h * u; j++) {
        final t = j / (h * u), wide = w * u * math.pow(t, .56);
        for (var i = 0.0; i < wide; i++) {
          final v = i / math.max(1, wide);
          put(
            x + 7 * u - t * 3 * u - i,
            base - h * u + j,
            v < .16 ? (.25, .3) : (v < .3 ? (.76, .5) : (.98, .7)),
            nx: -v * .12,
          );
        }
      }
    }
    final r = SceneRandom(1932);
    for (var x = .475 * b.span; x < .76 * b.span; x += r.range(4, 7) * u) {
      final s = r.range(5, 7.4) * u;
      disc(x, base - 11 * u, s, s * .8, (.25, .13));
      disc(x - s * .25, base - 12.6 * u, s * .55, s * .4, (.5, .22));
    }
    rect(.475 * b.span, base - 10 * u, .285 * b.span, 10 * u, (.2, .1));
  }

  // Washington.

  /// Obelisco y templo bajo de columnas, al otro lado del estanque.
  void _whiteObelisk() {
    final u = _scale(62), base = (hy - 5 * k).roundToDouble();
    _hill(.2 * b.span, .4 * b.span, 11 * k, (.42, .17), seed: 17);
    for (final at in const [.215, .25, .345, .385, .43]) {
      tree(at * b.span, 9 * k, _land.season);
    }
    // La aguja, sobre su loma: se estrecha hacia arriba y acaba en pirámide.
    final x = (.3 * b.span).roundToDouble(), tall = 47 * u;
    for (var j = 0.0; j < tall; j++) {
      final half = math.max(1.0, ((2 + j / tall * 1.4) * u).roundToDouble());
      final lit = math.max(1.0, (half * 1.3).roundToDouble());
      rect(x - half, base - tall + j, lit, 1, (.98, .7));
      rect(x - half + lit, base - tall + j, half * 2 - lit, 1, (.27, .24));
    }
    _peak(x, base - tall, 2 * u, 4 * u, lit: (.98, .7), dark: (.27, .24));
    lampRect(x - .5, base - tall - 5 * u, 1.2, 1.2, .5, .1);
    rect(x - 6 * u, base, 12 * u, math.max(1, 1.4 * u), (.96, .5));
    // El templete de columnas, con su escalera hasta el agua.
    final t = (.115 * b.span).roundToDouble(), foot = hy - 4 * u;
    face(t - 15 * u, foot - 14 * u, 30 * u, 14 * u, (.26, .2));
    _columns(t - 15 * u, foot - 11 * u, 30 * u, 11 * u, 8, (.96, .6));
    rect(t - 16.5 * u, foot - 14.5 * u, 33 * u, 3.6 * u, (.96, .6));
    rect(t - 16.5 * u, foot - 11.4 * u, 33 * u, 1, (.5, .32));
    rect(t - 11.5 * u, foot - 18 * u, 23 * u, 3.5 * u, (.76, .46));
    for (var i = 0; i < 3; i++) {
      rect(
        t - (17 + i * 1.6) * u,
        foot + i * 1.4 * u,
        (34 + i * 3.2) * u,
        math.max(1, 1.5 * u),
        (i.isEven ? .96 : .6, i.isEven ? .5 : .3),
      );
    }
  }

  /// Gran cúpula blanca sobre columnas, con dos alas largas.
  void _greatDome() {
    final u = _scale(66, share: 1), cx = (.775 * b.span).roundToDouble();
    final base = _ground;
    const pale = (.98, .6), side = (.44, .28), soft = (.76, .42);
    const gap = (.27, .17);
    // Un solo cuerpo largo: zócalo, columnas de punta a punta y cornisa seguida.
    void wing(double from, double wide, double tall, int columns) {
      final x = cx + from * u, w = wide * u;
      prism(x, base, w, tall * u, pale, side, part: .93);
      final inner = (w * .93).roundToDouble();
      _columns(
        x + u,
        base - (tall - 3) * u,
        inner - 2 * u,
        (tall - 7) * u,
        k < .75 ? columns ~/ 2 : columns,
        pale,
      );
      rect(x, base - (tall - 2.6) * u, inner, 1, soft);
      rect(x, base - 4 * u, inner, 1, side);
    }

    wing(-41, 82, 16, 20);
    for (final dx in const [-42.0, 25.0]) {
      wing(dx, 17, 18, 4);
      gable(cx + dx * u, base - 18 * u, 17 * u, 4 * u, (.76, .24), eaves: .4);
    }
    // El cuerpo del centro, con su frontón.
    prism(cx - 14 * u, base, 28 * u, 23 * u, pale, side, part: .92);
    wing(-13, 25, 19, 6);
    gable(cx - 14 * u, base - 19 * u, 27 * u, 5 * u, (.76, .24), eaves: .2);
    // El tambor: dos anillos, el de abajo con columnas a la redonda.
    void ring(double half, double y, double tall, Shade Function(double) tone) {
      final r = (half * u).roundToDouble();
      final top = (base - (y + tall) * u).roundToDouble();
      final foot = (base - y * u).roundToDouble();
      for (var i = -r; i <= r; i++) {
        rect(cx + i, top, 1, math.max(1, foot - top), tone(i / r));
      }
    }

    const shade = (.27, .2);
    Shade plain(double v) => v > .6 ? shade : pale;
    ring(13, 23, 2.4, plain);
    ring(
      11.4,
      25.4,
      9,
      (v) => (math.asin(v) * 3.4 + 9.25) % 1 < (k < .75 ? .6 : .5)
          ? plain(v)
          : gap,
    );
    ring(12.6, 34.4, 1.8, plain);
    ring(10.4, 36.2, 3, (v) => v > .6 ? shade : soft);
    // La cúpula, ancha y llena, con los nervios siguiendo la curva.
    final foot = (base - 39.2 * u).roundToDouble();
    final r = 10 * u, tall = 13 * u;
    for (var j = 0.0; j < tall; j++) {
      final t = (j + .5) / tall, half = r * math.pow(1 - t * t, .56);
      for (var i = -half.roundToDouble(); i <= half; i++) {
        final v = i / math.max(1, half);
        final rib =
            k > .75 &&
            half > 3 &&
            (math.asin(v.clamp(-1, 1)) * 2 + 9.1) % 1 < .24;
        put(
          cx + i,
          foot - 1 - j,
          v > .6
              ? shade
              : rib
              ? soft
              : pale,
        );
      }
    }
    // La linterna y la figura.
    ring(2.4, 51.4, 4.4, plain);
    ring(3, 55.4, 1, plain);
    rect(cx - .6 * u, base - 61 * u, math.max(1, 1.6 * u), 4.8 * u, (.2, .3));
    // La escalinata.
    for (var i = 0; i < 3; i++) {
      rect(
        cx - (9 + i * 2.4) * u,
        base - (4.2 - i * 1.4) * u,
        (17 + i * 4.8) * u,
        math.max(1, 1.4 * u),
        i.isEven ? (.98, .5) : (.6, .3),
      );
    }
  }
}

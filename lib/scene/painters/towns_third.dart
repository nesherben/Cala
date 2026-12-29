part of 'city_painter.dart';

/// Las ciudades de la 1.24. Mismas normas que las demás: vistas desde el agua, con los tonos
/// de las casas y sin copiar ningún edificio al detalle.
extension ThirdTowns on CityPainter {
  // Sevilla.

  /// La otra orilla: casas blancas y una torre redonda y baja junto al río.
  void _riverKeep() {
    final u = _scale(44), cx = (.3 * b.span).roundToDouble();
    _row(1220, 0, .46, (9, 14), (9, 15), (.95, .46), (.6, .24), roof: 2);
    final base = hy.toDouble();
    _rampart(cx - 9 * u, cx + 3 * u, base, 23 * u, (.96, .6));
    _rampart(cx + 3 * u, cx + 9 * u, base, 23 * u, (.5, .28));
    _rampart(cx - 5 * u, cx + 2 * u, base - 23 * u, 10 * u, (.96, .6));
    _rampart(cx + 2 * u, cx + 5 * u, base - 23 * u, 10 * u, (.5, .28));
    dome(cx, base - 34 * u, 3 * u, 4 * u, (.76, .5), .2);
    rect(cx - 9 * u, base - 21 * u, 18 * u, 1, (.25, .2));
    for (final (dx, y) in const [(-5.0, 17.0), (0.0, 17.0), (-5.0, 9.0)]) {
      lampRect(cx + dx * u, base - y * u, 1.6 * u, 3.4 * u, .05, .2);
    }
  }

  /// Torre alta con campanario por cuerpos, y a su lado la catedral de contrafuertes.
  void _bellTower() {
    final u = _scale(80, share: 1), cx = (.87 * b.span).roundToDouble();
    final base = _ground;
    const stone = (.96, .6), side = (.5, .28);
    final left = cx - 37 * u;
    prism(left, base, 32 * u, 27 * u, (.76, .42), side, part: .86);
    prism(left + 8 * u, base - 27 * u, 17 * u, 7 * u, stone, side, part: .8);
    dome(left + 16 * u, base - 34 * u, 5 * u, 6 * u, (.25, .24), .24);
    for (var i = 0; i < 6; i++) {
      final x = left + i * 6 * u;
      rect(x, base - 30 * u, math.max(1, 1.8 * u), 30 * u, stone);
      _peak(x + .9 * u, base - 30 * u, 1.2 * u, 5 * u);
      if (i < 5) {
        lampRect(x + 3 * u, base - 23 * u, 1.8 * u, 6 * u, .05, .16 + i * .04);
      }
    }
    // El cuerpo liso, con sus huecos en el eje y paños de red a los lados.
    prism(cx - 7 * u, base, 14 * u, 47 * u, stone, side, part: .68);
    for (final y in const [41.0, 31.0, 21.0]) {
      rect(cx - 5.6 * u, base - y * u, 1, 8 * u, (.76, .42));
      rect(cx + .6 * u, base - y * u, 1, 8 * u, (.76, .42));
      lampRect(cx - 3 * u, base - y * u + u, 2 * u, 5 * u, .05, .15);
    }
    rect(cx - 8 * u, base - 48 * u, 16 * u, math.max(1, 1.6 * u), (.98, .7));
    // Las campanas, en sus arcos.
    prism(cx - 7 * u, base - 48 * u, 14 * u, 10 * u, stone, side, part: .68);
    for (final dx in const [-5.6, -1.6]) {
      lampRect(cx + dx * u, base - 56 * u, 2.4 * u, 6 * u, .05, .12);
    }
    rect(cx - 7.6 * u, base - 59 * u, 15.2 * u, math.max(1, 1.2 * u), (
      .25,
      .2,
    ));
    prism(cx - 4.6 * u, base - 59 * u, 9.2 * u, 7 * u, stone, side, part: .66);
    lampRect(cx - 2 * u, base - 65 * u, 2 * u, 4.4 * u, .05, .12);
    prism(cx - 2.6 * u, base - 66 * u, 5.2 * u, 5 * u, stone, side, part: .66);
    dome(cx, base - 71 * u, 2.6 * u, 3 * u, (.25, .24), .2);
    // La veleta.
    rect(cx, base - 79 * u, 1, 6 * u, (.1, .2));
    rect(cx - u, base - 77 * u, math.max(1, 2 * u), 2 * u, (.1, .2));
  }

  // Granada.

  /// Sierra nevada, larga y cercana, que cruza todo el fondo.
  void _snowRange() => _grainy(() {
    for (final (at, half, h) in const [
      (.1, .34, 27.0),
      (.42, .3, 34.0),
      (.98, .4, 30.0),
      (.62, .34, 36.0),
    ]) {
      cone(
        at * b.span,
        half * b.span,
        math.min(_room * .5, h) * k,
        (.56, .24),
        blunt: 1.15,
        power: 1.1,
        snow: at > .6 ? .68 : .46,
      );
    }
  });

  /// Palacio de torres cuadradas y murallas sobre una colina arbolada.
  void _redPalace() {
    final u = _scale(72, share: 1);
    _row(1492, 0, .46, (9, 14), (9, 15), (.95, .46), (.6, .24), roof: 2);
    final cx = .78 * b.span, top = hy - 25 * u;
    _hill(cx, .4 * b.span, 28 * u, (.3, .13), round: 3, seed: 92);
    _rampart(cx - 41 * u, cx + 42 * u, top + 3 * u, 9 * u, (.76, .38));
    // Torres de distinto alto, la mayor junto al centro.
    for (final (dx, w, h) in const [
      (-41.0, 11.0, 17.0),
      (-24.0, 9.0, 14.0),
      (-11.0, 18.0, 27.0),
      (13.0, 10.0, 15.0),
      (28.0, 14.0, 21.0),
    ]) {
      final x = cx + dx * u, y = top + 4 * u;
      _rampart(x, x + w * .66 * u, y, h * u, (.96, .52));
      _rampart(x + w * .66 * u, x + w * u, y, h * u, (.5, .26));
      for (var i = 0; i < (w > 12 ? 3 : 1); i++) {
        lampRect(
          x + (1.8 + i * 3.4) * u,
          y - (h - 5) * u,
          math.max(1, 1.7 * u),
          3.6 * u,
          .05,
          .14 + i * .05,
        );
      }
    }
    // Un pabellón de tejado bajo entre dos torres.
    prism(cx - 33 * u, top + 3 * u, 12 * u, 12 * u, (.76, .4), (.5, .24));
    gable(cx - 33 * u, top - 9 * u, 12 * u, 3 * u, (.25, .14), eaves: .4);
    final r = SceneRandom(1238);
    for (var at = .49; at < 1; at += r.range(.018, .036)) {
      cypress(at * b.span, r.range(8, 13) * u);
    }
  }

  // Florencia.

  /// Puente de arcos con casas encima.
  void _houseBridge() {
    final end = b.span * .47, deck = hy - 9 * k;
    _hill(.2 * b.span, 90 * k, math.min(17, _room * .2) * k, (
      .56,
      .22,
    ), seed: 6);
    _stoneArches(end, deck, (.76, .4));
    final r = SceneRandom(1345);
    for (var at = .07; at < .39;) {
      final w = r.range(8, 12), h = r.range(9, 13), x = at * b.span;
      final middle = (at - .23).abs() < .03;
      if (!middle) {
        final fw = prism(
          x,
          deck + k,
          w * k,
          h * k,
          r.next() < .5 ? (.96, .5) : (.76, .4),
          (.5, .24),
          rim: false,
        );
        gable(x, deck + k - h * k, w * k, 2.4 * k, (.25, .14), eaves: .4);
        lampRect(
          x + fw * .3,
          deck - h * .62 * k,
          1.6 * k,
          2.6 * k,
          .05,
          r.next() * .4,
        );
      }
      at += w * k / b.span;
    }
    // El paso alto que las une.
    rect(.07 * b.span, deck - 8.4 * k, .33 * b.span, math.max(1, 1.2 * k), (
      .25,
      .14,
    ));
    rect(0, deck, end, math.max(1, 1.2 * k), (.96, .46));
  }

  /// Gran cúpula de gajos con su linterna y un campanario esbelto.
  void _ribbedDome() {
    final u = _scale(72, share: 1), cx = (.86 * b.span).roundToDouble();
    final base = hy.toDouble();
    const pale = (.96, .56), side = (.5, .26);
    _row(1420, .465, 1, (11, 16), (13, 20), (.8, .38), (.5, .2), roof: 3);
    // La nave.
    prism(cx - 42 * u, base, 40 * u, 28 * u, pale, side, part: .9);
    gable(cx - 42 * u, base - 28 * u, 40 * u, 5 * u, (.25, .15), eaves: .4);
    for (var i = 0; i < 4; i++) {
      disc(cx - (36 - i * 6) * u, base - 24 * u, 1.6 * u, 1.6 * u, (.05, .1));
    }
    // El tambor y la cúpula, más alta que media esfera.
    prism(cx - 14 * u, base, 28 * u, 34 * u, pale, side, part: .7);
    for (final dx in const [-10.0, -3.0, 4.0]) {
      lampRect(cx + dx * u, base - 31 * u, 2.6 * u, 3 * u, .05, .2);
    }
    final high = 23 * u;
    for (var j = 0.0; j < high; j++) {
      final t = j / high,
          half = 14.5 * u * math.pow(1 - math.pow(1 - t, 2.1), .56);
      for (var i = -half; i <= half; i++) {
        final v = i / math.max(1, half);
        put(
          cx + i,
          base - 34 * u - high + j,
          v > .36 ? (.2, .15) : (.36, .27),
          nx: v * .2,
          ny: .05,
        );
      }
    }
    // Los nervios claros.
    for (var j = 2.0; j < high; j++) {
      final half = 14.5 * u * math.pow(1 - math.pow(1 - j / high, 2.1), .56);
      for (final v in const [-.5, .3]) {
        put(cx + v * half, base - 34 * u - high + j, (.96, .5));
      }
    }
    rect(cx - 15 * u, base - 35 * u, 30 * u, math.max(1, 1.4 * u), (.98, .6));
    rect(cx - 1.6 * u, base - 62 * u, 3.6 * u, 5.4 * u, pale);
    _peak(cx, base - 62 * u, 1.8 * u, 4 * u);
    // El campanario.
    final x = cx - 47 * u;
    prism(x, base, 9 * u, 52 * u, pale, side, part: .68);
    for (final y in const [48.0, 36.0, 25.0]) {
      lampRect(x + 1.8 * u, base - y * u, 2.2 * u, 6 * u, .05, .16);
      rect(x - .6 * u, base - (y - 8) * u, 10 * u, math.max(1, u), (.76, .42));
    }
    rect(x - u, base - 53 * u, 11 * u, math.max(1, 1.6 * u), (.98, .6));
  }

  // Budapest.

  /// Puente de cadenas con dos pórticos de piedra, y las colinas de la otra orilla.
  void _chainBridge() {
    const l = .13, r = .35;
    final u = _scale(44), end = b.span * .47, deck = hy - 9 * k;
    _hill(.1 * b.span, 74 * k, math.min(22, _room * .26) * k, (
      .54,
      .22,
    ), seed: 40);
    _cables(l, r, 29 * u, deck, (.15, .16));
    for (final at in const [l, r]) {
      final x = (at * b.span).roundToDouble();
      prism(x - 6 * u, hy.toDouble(), 12 * u, 30 * u, (.96, .56), (.5, .28));
      rect(x - 7.4 * u, hy - 31.6 * u, 15 * u, math.max(1, 2 * u), (.98, .66));
      rect(x - 5 * u, hy - 34 * u, 10 * u, 2.6 * u, (.76, .44));
      _opening(x - 3 * u, deck, 6 * u, 15 * u, round: true);
      rect(x - 7.4 * u, hy - 4 * u, 15 * u, 4 * u, (.5, .28));
    }
    _deck(end, deck);
  }

  /// Parlamento largo junto al río: agujas en fila y una cúpula en el centro.
  void _riverPalace() {
    final u = _scale(k < .75 ? 76 : 66, share: 1),
        cx = (.76 * b.span).roundToDouble();
    final base = _ground;
    const pale = (.96, .58), side = (.5, .28);
    final half = 45 * u;
    prism(cx - half, base, half * 2, 25 * u, pale, side, part: .94, rim: false);
    gable(
      cx - half,
      base - 25 * u,
      half * 2,
      6 * u,
      (.25, .18),
      eaves: .2,
      steep: .04,
    );
    for (var i = 0; i < 15; i++) {
      final x = cx - half + (2 + i * 5.9) * u;
      lampRect(
        x + 1.6 * u,
        base - 22 * u,
        1.6 * u,
        6 * u,
        .05,
        .12 + i % 4 * .07,
      );
      lampRect(
        x + 1.6 * u,
        base - 12 * u,
        1.6 * u,
        5 * u,
        .05,
        .2 + i % 3 * .08,
      );
      rect(x - .4 * u, base - 27 * u, 1, 27 * u, (.76, .42));
      if (i.isEven) _peak(x, base - 27 * u, u, 5 * u);
    }
    // Los cuerpos de los lados, con dos agujas cada uno.
    for (final dx in const [-26.0, 26.0]) {
      prism(cx + (dx - 7) * u, base, 14 * u, 31 * u, pale, side, part: .7);
      gable(cx + (dx - 7) * u, base - 31 * u, 14 * u, 6 * u, (
        .25,
        .18,
      ), eaves: .2);
      for (final i in const [-4.6, -.8]) {
        lampRect(cx + (dx + i) * u, base - 27 * u, 1.8 * u, 7 * u, .05, .18);
        lampRect(cx + (dx + i) * u, base - 13 * u, 1.8 * u, 5 * u, .05, .26);
      }
      for (final s in const [-7.0, 7.0]) {
        rect(cx + (dx + s - 1) * u, base - 38 * u, 2 * u, 38 * u, (.76, .46));
        _peak(cx + (dx + s) * u, base - 38 * u, 1.6 * u, 10 * u);
      }
    }
    prism(cx - 10 * u, base, 20 * u, 36 * u, pale, side, part: .68);
    _opening(cx - 4.4 * u, base, 5 * u, 13 * u, round: true);
    for (final dx in const [-7.0, -2.0, 3.0]) {
      lampRect(cx + dx * u, base - 33 * u, 2 * u, 7 * u, .05, .14);
    }
    _cap(cx, base - 36 * u, 10.5 * u, 16 * u, (.36, .28), (.12, .16));
    for (var t = 0.0; t < 1; t += .05) {
      put(cx - 4.6 * u * math.sqrt(1 - t * t), base - (36 + 16 * t) * u, (
        .76,
        .44,
      ));
    }
    rect(cx - 11 * u, base - 37 * u, 22 * u, math.max(1, 1.4 * u), (.96, .6));
    rect(cx - 1.4 * u, base - 56 * u, 3 * u, 5 * u, pale);
    _peak(cx, base - 56 * u, 1.6 * u, 9 * u);
  }

  // Edimburgo.

  /// Colina larga y pelada, casas de piedra y la torre del reloj de la estación.
  void _saltHill() {
    final u = _scale(46);
    _hill(.13 * b.span, 62 * u, 31 * u, (.48, .2), round: 1.6, seed: 251);
    _row(1767, 0, .46, (9, 14), (11, 18), (.6, .32), (.36, .18), roof: 3);
    final x = (.36 * b.span).roundToDouble(), base = hy.toDouble();
    prism(x - 5 * u, base, 11 * u, 33 * u, (.76, .42), (.5, .24));
    rect(x - 6 * u, base - 34 * u, 13 * u, math.max(1, 1.4 * u), (.96, .5));
    disc(x - 1.4 * u, base - 28 * u, 3.2 * u, 3.2 * u, (.1, .16));
    disc(x - 1.4 * u, base - 28 * u, 2.2 * u, 2.2 * u, (.98, .95));
    rect(x - 1.4 * u, base - 29.6 * u, 1, math.max(1, 2 * u), (.05, .05));
    _cap(x + .5 * u, base - 34 * u, 5 * u, 5.4 * u, (.25, .2), (.05, .12));
    _peak(x + .5 * u, base - 39 * u, 1.4 * u, 6 * u);
  }

  /// Castillo sobre un peñón cortado a pico.
  void _rockCastle() {
    final u = _scale(76, share: 1), cx = .79 * b.span;
    _grainy(() {
      for (var x = (.47 * b.span).floor(); x < b.width; x++) {
        final t = (x - cx) / (45 * u);
        final rough = noise.soft(x * 5 / k, 71) - .5;
        final up =
            (13 + 22 * (1 - smoothstep(.62, 1.05, t.abs())) + rough * 5) * u;
        for (var y = (hy - up).floor(); y < hy; y++) {
          final g = gully(
            x.toDouble(),
            y.toDouble(),
            seed: 3,
            wide: 7,
            long: .5,
          );
          final shade = smoothstep(-.2, .7, t + g.cut * .8) * .16;
          put(x, y, (
            .42 - shade + g.cut * .4,
            .2 - shade * .4 + g.cut * .16,
          ), nx: g.turn * 2 + t * .1);
        }
      }
    });
    final top = hy - 32 * u;
    _rampart(cx - 31 * u, cx + 31 * u, top + 3 * u, 8 * u, (.76, .42));
    for (final (dx, w, h, roof) in const [
      (-24.0, 15.0, 16.0, 4.0),
      (-8.0, 11.0, 22.0, 5.0),
      (3.0, 20.0, 14.0, 5.0),
    ]) {
      final x = cx + dx * u, y = top - 2 * u;
      final fw = prism(x, y, w * u, h * u, (.96, .5), (.5, .24), rim: false);
      gable(x, y - h * u, w * u, roof * u, (.25, .15), eaves: .3);
      for (var i = 0.0; i < fw - 2 * u; i += 4 * u) {
        lampRect(x + 1.6 * u + i, y - (h - 4) * u, 1.5 * u, 3 * u, .05, .16);
      }
    }
    // La batería redonda, a la derecha y en primer término.
    _rampart(cx + 8 * u, cx + 27 * u, top + 6 * u, 10 * u, (.96, .52));
    _rampart(cx + 27 * u, cx + 32 * u, top + 6 * u, 10 * u, (.5, .26));
    for (var i = 0; i < 4; i++) {
      rect(cx + (11 + i * 4) * u, top + 1 * u, math.max(1, 1.6 * u), 2 * u, (
        .05,
        .1,
      ));
    }
    rect(cx - 3 * u, top - 38 * u, 1, 10 * u, (.1, .2));
    rect(cx - 2 * u, top - 38 * u, 5 * u, 3 * u, (.96, .6));
  }

  // Copenhague.

  /// La otra orilla, con una aguja retorcida, un velero y molinos en el mar.
  void _twistedSpire() {
    final u = _scale(56), base = hy.toDouble();
    for (final (at, h) in const [(.035, 22.0), (.1, 25.0)]) {
      final x = (at * b.span).roundToDouble(), y = base - h * u;
      rect(x, y, math.max(1, 1.2 * u), h * u, (.96, .4));
      for (final a in const [-.3, 1.8, 3.9]) {
        for (var t = 0.0; t < 9 * u; t++) {
          put(x + math.cos(a + at * 9) * t, y + math.sin(a + at * 9) * t, (
            .96,
            .4,
          ));
        }
      }
    }
    _row(1624, .25, .46, (9, 13), (10, 16), (.76, .36), (.5, .2), roof: 3);
    final x = (.33 * b.span).roundToDouble();
    prism(x - 9 * u, base, 24 * u, 17 * u, (.6, .32), (.36, .18), rim: false);
    gable(x - 9 * u, base - 17 * u, 24 * u, 5 * u, (.25, .2), eaves: .3);
    prism(x - 4 * u, base, 9 * u, 26 * u, (.76, .42), (.5, .24));
    lampRect(x - 1.6 * u, base - 23 * u, 2 * u, 4 * u, .05, .15);
    // Las colas trenzadas: una franja que da vueltas y se afila.
    for (var j = 0.0; j < 27 * u; j++) {
      final t = j / (27 * u), half = math.max(.5, 3.4 * u * math.pow(t, .8));
      for (var i = -half; i <= half; i++) {
        final turn = (i / math.max(1, half) * .7 + t * 6) % 1 < .5;
        put(x + .5 * u + i, base - 53 * u + j, turn ? (.5, .3) : (.2, .18));
      }
    }
    // Un velero antiguo, amarrado.
    final at = (.2 * b.span).roundToDouble();
    for (var i = -12 * u; i <= 12 * u; i++) {
      final v = i / (12 * u), up = v * v * 2.6 * u;
      rect(at + i, base - 4 * u - up, 1, 4 * u + up * .5, (.08, .07));
      rect(at + i, base - 4 * u - up, 1, 1, (.96, .5));
    }
    for (final (dx, h) in const [(-5.0, 27.0), (4.0, 23.0)]) {
      rect(at + dx * u, base - h * u, 1, (h - 4) * u, (.08, .1));
      for (var j = 0.0; j < (h - 12) * u; j++) {
        final v = j / ((h - 12) * u);
        rect(at + dx * u + 1, base - (h - 3) * u + j, (1 + v * 6) * u, 1, (
          .96,
          .56,
        ));
      }
    }
  }

  /// Fila de casas estrechas de colores.
  void _harborRow() {
    final u = _scale(46, share: 1);
    _row(1673, .465, 1, (10, 14), (25, 34), (.6, .28), (.42, .17), roof: 4);
    final base = _ground;
    if (k < .75) {
      for (final (i, at) in const [.48, .57, .66, .75, .84, .93].indexed) {
        final w = (.084 * b.span).roundToDouble(),
            h = (const [17, 21, 18, 22, 19, 16][i] * u).roundToDouble();
        final x = (at * b.span).roundToDouble();
        prism(
          x,
          base,
          w,
          h,
          i.isEven ? (.96, .5) : (.5, .28),
          (.25, .16),
          part: .86,
          rim: false,
        );
        gable(x, base - h, w, 3 * u, (.25, .15), eaves: 0);
        panes(x, base - h, w, h, row: 6, column: 4, clear: 3);
      }
    }
  }
}

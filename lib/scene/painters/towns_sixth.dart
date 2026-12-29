part of 'city_painter.dart';

/// La otra mitad de las que completan las cincuenta.
extension SixthTowns on CityPainter {
  static const _pale = (.98, .56), _shade = (.5, .28), _dark = (.25, .16);

  // Cuzco.

  /// Nevados, bancales de piedra y una llama en la orilla.
  void _stoneSteps() {
    _grainy(() {
      for (final (at, half, h) in const [
        (.3, .28, 40.0),
        (.02, .3, 34.0),
        (.62, .34, 34.0),
        (.95, .3, 38.0),
      ]) {
        cone(
          at * b.span,
          half * b.span,
          math.min(_room * .5, h) * k,
          (.5, .22),
          blunt: 1.1,
          power: 1,
          snow: .58,
        );
      }
    });
    final u = _scale(46), base = hy.toDouble();
    // Cada bancal, con su muro claro y su franja de hierba.
    for (var i = 5; i >= 0; i--) {
      final y = base - (3 + i * 4) * u;
      final end = (.35 - i * .035) * b.span;
      for (var x = 0.0; x < end; x++) {
        final v = x / end, drop = math.pow(v, 4) * 3 * u;
        rect(x, y + drop, 1, 4.6 * u, (.36, .15));
        rect(x, y + drop + 1.4 * u, 1, math.max(1, 2 * u), (.76, .36));
      }
    }
    // La llama.
    _hill(.38 * b.span, .2 * b.span, 5 * u, (.36, .15), round: 4, seed: 9);
    final x = (.375 * b.span).roundToDouble(), foot = base - 3 * u;
    for (final dx in const [0.0, 2.0, 7.0, 9.0]) {
      rect(x + dx * u, foot - 5 * u, math.max(1, 1.2 * u), 5 * u, (.98, .4));
    }
    rect(x - u, foot - 9 * u, 12 * u, 5 * u, (.98, .5));
    rect(x - u, foot - 5 * u, 12 * u, 1, _dark);
    rect(x + 2 * u, foot - 9 * u, 5 * u, 3 * u, (.25, .2));
    rect(x + 8.6 * u, foot - 16 * u, math.max(1, 2.6 * u), 8 * u, (.98, .5));
    rect(x + 8.6 * u, foot - 17 * u, 4.6 * u, 2.6 * u, (.98, .5));
    rect(x + 8.6 * u, foot - 19 * u, 1, 2 * u, (.98, .5));
    rect(x + 10.4 * u, foot - 19 * u, 1, 2 * u, (.98, .5));
    rect(x + 11.4 * u, foot - 16.6 * u, 1, 1, (.05, .05));
  }

  /// Casas que trepan por la ladera, y la iglesia de dos torres sobre muros de piedra.
  void _incaSquare() {
    final u = _scale(60, share: 1), base = _ground;
    _hill(.86 * b.span, .42 * b.span, 34 * u, (.36, .15), round: 3, seed: 47);
    final r = SceneRandom(3399);
    for (final (y, from) in const [(24.0, .66), (18.0, .58), (12.0, .52)]) {
      for (var at = from; at < 1; at += r.range(.05, .075)) {
        final x = at * b.span, w = r.range(8, 11) * u;
        prism(x, base - y * u, w, 6 * u, (.96, .46), _shade, rim: false);
        gable(x, base - (y + 6) * u, w, 3 * u, (.25, .15), eaves: .3);
        lampRect(x + 2 * u, base - (y + 4) * u, 1.4 * u, 2 * u, .05, r.next());
      }
    }
    final cx = (.83 * b.span).roundToDouble();
    // Los sillares, sin una junta igual a otra.
    _stones(cx - 31 * u, cx + 33 * u, base, 7 * u, u);
    final up = base - 7 * u;
    prism(cx - 9 * u, up, 19 * u, 23 * u, _pale, _shade, part: .92);
    _peak(cx, up - 23 * u, 9 * u, 6 * u, lit: _pale, dark: _shade);
    _opening(cx - 3 * u, up, 6 * u, 11 * u, round: true);
    _opening(cx - 1.6 * u, up - 14 * u, 3.4 * u, 5 * u, round: true);
    rect(cx - 9 * u, up - 12.6 * u, 17 * u, 1, _shade);
    for (final dx in const [-15.5, 15.5]) {
      final x = cx + dx * u;
      prism(x - 6.5 * u, up, 13 * u, 21 * u, _pale, _dark, part: .72);
      rect(x - 7.4 * u, up - 21 * u, 15 * u, math.max(1, 1.5 * u), (.76, .4));
      prism(x - 5 * u, up - 21.6 * u, 10 * u, 9 * u, _pale, _dark, part: .72);
      _opening(x - 3.6 * u, up - 22.6 * u, 4 * u, 6.4 * u, round: true);
      _cap(x, up - 30 * u, 5 * u, 5 * u, (.76, .42), _dark);
      rect(x - .5, up - 38 * u, 1, 3.4 * u, (.08, .12));
      lampRect(x - 3 * u, up - 14 * u, 2 * u, 3 * u, .05, .25);
    }
  }

  /// Muro de piedras desiguales, bien encajadas.
  void _stones(double from, double to, double base, double h, double u) {
    rect(from, base - h, to - from, h, (.76, .38));
    rect(from, base - h, to - from, 1, _pale);
    if (k < .75) return;
    final r = SceneRandom(1450), row = math.max(2.0, h / 3);
    for (var j = 0; j < 3; j++) {
      rect(from, base - j * row - 1, to - from, 1, (.36, .2));
      for (var x = from + r.range(1, 5) * u; x < to; x += r.range(4, 9) * u) {
        rect(x, base - (j + 1) * row, 1, row, (.36, .2));
      }
    }
  }

  // Buenos Aires.

  /// Puente de hierro del barrio del puerto, con su barquilla colgada.
  void _ironFerry() {
    final u = _scale(54), base = hy.toDouble();
    _row(1536, 0, .46, (9, 14), (7, 12), (.76, .36), (.5, .22));
    const iron = (.08, .07);
    final left = .06 * b.span, right = .37 * b.span;
    final wide = 9 * u, high = 36 * u, beam = 5 * u;
    for (final x in [left, right]) {
      _stroke(x, base, x + 1.5 * u, base - high, iron);
      _stroke(x + wide, base, x + wide - 1.5 * u, base - high, iron);
      for (var y = 0.0; y < high - 3 * u; y += 7 * u) {
        _stroke(x + u, base - y, x + wide - u, base - y - 7 * u, _dark);
        _stroke(x + wide - u, base - y, x + u, base - y - 7 * u, _dark);
      }
    }
    final from = left - 3 * u, to = right + wide + 3 * u;
    final top = (base - high - beam).roundToDouble();
    rect(from, top, to - from, math.max(1, u), (.08, .5));
    rect(from, top + beam, to - from, math.max(1, u), iron);
    for (var x = from; x < to - beam; x += beam) {
      _stroke(x, top, x + beam, top + beam, _dark);
      _stroke(x, top + beam, x + beam, top, _dark);
    }
    // Luces de posición en las esquinas.
    for (final x in [from, to]) {
      lampRect(x, top - u, math.max(1, u), math.max(1, u), .08, .1);
    }
    final car = .21 * b.span;
    for (final dx in const [0.0, 13.0]) {
      _stroke(car + dx * u, top + beam, car + dx * u, base - 9 * u, iron);
    }
    rect(car - u, base - 9 * u, 16 * u, 5 * u, (.98, .5));
    rect(car - 2 * u, base - 4 * u, 18 * u, math.max(1, 1.4 * u), iron);
    for (final dx in const [1.0, 5.4, 10.0]) {
      lampRect(car + dx * u, base - 7.6 * u, 2 * u, 2 * u, .1, .2);
    }
  }

  /// Avenida de cúpulas de pizarra, con una aguja blanca en medio.
  void _avenue() {
    final u = _scale(72, share: 1), cx = (.825 * b.span).roundToDouble();
    _row(1816, .465, 1, (11, 15), (18, 27), (.76, .36), (.5, .22), busy: .7);
    final base = _ground;
    // La aguja, robusta y acabada en punta.
    final tall = (57 * u).roundToDouble();
    for (var j = 0.0; j < tall; j++) {
      final half = ((3 + j / tall * 1.6) * u).roundToDouble();
      final lit = (half * 1.3).roundToDouble();
      rect(cx - half, base - tall + j, lit, 1, (.98, .66));
      rect(cx - half + lit, base - tall + j, half * 2 - lit, 1, _dark);
    }
    _peak(cx, base - tall, 3 * u, 5 * u, lit: (.98, .66), dark: _dark);
    lampRect(cx - u, base - tall + 2 * u, math.max(1, 1.4 * u), 2 * u, .1, .1);
    // Las dos esquinas de la avenida.
    for (final (dx, w, h) in const [(-34.0, 26.0, 26.0), (9.0, 26.0, 29.0)]) {
      final x = cx + dx * u;
      final fw = prism(x, base, w * u, h * u, _pale, _shade, part: .84);
      panes(x, base - h * u, fw, h * u, row: 6, column: 5, clear: 7);
      rect(x - u, base - h * u, (w + 2) * u, math.max(1, 1.4 * u), (.76, .4));
      rect(x, base - 7 * u, fw, 1, (.5, .3));
      for (var i = 0; i < 4; i++) {
        _opening(x + (1.6 + i * 5.2) * u, base, 3.6 * u, 5.4 * u, round: true);
      }
      final at = x + (dx < 0 ? 19 : 6) * u, up = base - h * u;
      _drum(at, up, 5 * u, 5 * u, posts: 2.4);
      _cap(at, up - 5 * u, 5.6 * u, 9 * u, (.25, .22), (.08, .08));
      _drum(at, up - 13 * u, 1.4 * u, 3 * u, side: _shade);
      _peak(at, up - 16 * u, 1.6 * u, 5 * u);
    }
  }

  // Katmandú.

  /// La cordillera, muy alta, y un templo de tejados en la colina.
  void _highPeaks() {
    _grainy(() {
      // Detrás de la cúpula, la roca: blanca sobre blanco se perdería.
      for (final (at, half, h, snow) in const [
        (.42, .26, 46.0, .36),
        (.0, .26, 42.0, .36),
        (.98, .34, 40.0, .8),
        (.2, .28, 58.0, .36),
        (.68, .34, 44.0, .8),
      ]) {
        cone(
          at * b.span,
          half * b.span,
          math.min(_room * .6, h) * k,
          (.54, .24),
          blunt: 1.05,
          power: 1.2,
          snow: snow,
        );
      }
    });
    final u = _scale(50), base = hy.toDouble();
    _hill(.2 * b.span, .42 * b.span, 16 * u, (.36, .15), round: 3, seed: 71);
    final x = (.24 * b.span).roundToDouble(), y = base - 13 * u;
    rect(x - 10 * u, y, 20 * u, 3 * u, (.76, .4));
    for (final (half, wall, at, roof) in const [
      (6.0, 7.0, 0.0, 11.0),
      (4.2, 6.0, 9.0, 8.4),
      (2.6, 5.0, 17.0, 6.0),
    ]) {
      prism(x - half * u, y - at * u, half * 2 * u, (wall + 2) * u, (
        .76,
        .4,
      ), _dark);
      lampRect(x - half * .4 * u, y - at * u - 5 * u, 1.6 * u, 3 * u, .05, .2);
      _peak(
        x,
        y - (at + wall) * u,
        roof * u,
        5 * u,
        lit: (.25, .2),
        dark: (.08, .07),
      );
      rect(x - roof * u, y - (at + wall) * u, roof * 2 * u, 1, (.96, .5));
    }
    rect(x, y - 31 * u, 1, 4 * u, (.98, .6));
    for (final at in const [.05, .1, .15, .34, .39, .43]) {
      pine(at * b.span, (9 + at * 9) * u);
    }
  }

  /// Gran cúpula blanca y baja, con su aguja dorada y banderines al viento.
  void _greatStupa() {
    final u = _scale(66, share: 1), cx = (.775 * b.span).roundToDouble();
    final base = _ground;
    // Las gradas.
    for (final (half, y) in const [(42.0, 0.0), (35.0, 4.0), (28.0, 8.0)]) {
      final x = (cx - half * u).roundToDouble(), w = half * 2 * u;
      prism(x, base - y * u, w, 4 * u, (.76, .42), _shade, part: .8);
      rect(x, base - (y + 4) * u, w * .8, math.max(1, 1.2 * u), _pale);
      if (y == 0) {
        for (var i = 2.0; i < half * 1.6 - 2; i += 6) {
          lampRect(x + i * u, base - 2.4 * u, math.max(1, 1.6 * u), 1, .2, .2);
        }
      }
    }
    final foot = (base - 12 * u).roundToDouble(), r = 25 * u, high = 17 * u;
    for (var j = 0.0; j < high; j++) {
      final t = (j + .5) / high, half = r * math.pow(1 - t * t, .48);
      for (var i = -half.roundToDouble(); i <= half; i++) {
        final v = i / r;
        put(
          cx + i,
          foot - 1 - j,
          v > .62 - t * .2
              ? _dark
              : v > .36 - t * .2
              ? (.76, .44)
              : (.98, .66),
        );
      }
    }
    // La guirnalda ocre que cae por la cúpula.
    for (var i = -20 * u; i <= 20 * u; i++) {
      final wave = (math.sin(i / (20 * u) * math.pi * 3).abs() * 3 + 6) * u;
      put(cx + i, foot - wave, _shade);
    }
    // El cubo de los ojos.
    final top = foot - high + u;
    prism(cx - 6.4 * u, top, 13 * u, 8 * u, _pale, _shade, part: .82);
    final eye = math.max(1.0, (2.6 * u).roundToDouble());
    for (final dx in const [-5.0, .6]) {
      lampRect(cx + dx * u, top - 5.4 * u, eye, math.max(1, 1.2 * u), .05, .1);
    }
    rect(cx - 1.4 * u, top - 3.6 * u, 1, math.max(1, 1.8 * u), (.08, .06));
    rect(cx - 7.4 * u, top - 9 * u, 15 * u, math.max(1, 1.4 * u), (.25, .2));
    // La aguja de anillos, con su sombrilla.
    final rings = k < .75 ? 4 : 8;
    for (var i = 0; i < rings; i++) {
      final half = 5.4 * u * (1 - i / rings * .78), step = 16 / rings;
      final y = top - (9 + (i + 1) * step) * u;
      rect(cx - half, y, half * 1.4, step * u, i.isEven ? _pale : (.5, .4));
      rect(cx + half * .4, y, half * .6, step * u, _dark);
    }
    rect(cx - 3.4 * u, top - 27 * u, 7 * u, math.max(1, 1.8 * u), (.98, .66));
    _peak(cx, top - 27 * u, 1.6 * u, 5 * u, lit: (.98, .66), dark: _dark);
    // Los banderines, de la punta a las esquinas.
    for (final side in const [-1, 1]) {
      final steps = (42 * u).floor(), from = top - 26 * u;
      for (var i = 3; i < steps; i++) {
        final t = i / steps, x = cx + side * i;
        final y = from + (base - 6 * u - from) * (t * .72 + t * t * .28);
        put(x, y, _dark);
        if (i % math.max(3, (4 * u).round()) < math.max(1, 2 * u)) {
          final odd = (i ~/ math.max(3, (4 * u).round())).isOdd;
          rect(x, y + 1, 1, math.max(1, 2 * u), odd ? _pale : (.08, .1));
        }
      }
    }
  }

  // Samarcanda.

  /// Cúpula de gajos sobre un tambor alto, entre casas de adobe.
  void _bluedome() {
    final u = _scale(52), base = hy.toDouble();
    _hill(.3 * b.span, .4 * b.span, 12 * k, (.56, .22), seed: 29);
    _row(1404, 0, .46, (9, 14), (7, 12), (.95, .46), (.6, .24));
    final cx = (.22 * b.span).roundToDouble();
    prism(cx - 12 * u, base, 24 * u, 17 * u, _pale, _shade, part: .8);
    _opening(cx - 5.6 * u, base, 7 * u, 13 * u, round: true);
    _drum(cx, base - 17 * u, 7 * u, 10 * u, side: _shade);
    rect(cx - 7 * u, base - 24 * u, 10 * u, math.max(1, 1.4 * u), _dark);
    _ribs(cx, base - 27 * u, 8.6 * u, 14 * u);
    for (final dx in const [-19.0, 19.0]) {
      final x = cx + dx * u;
      _drum(x, base, 2.2 * u, 30 * u, side: _shade);
      rect(x - 3 * u, base - 30 * u, 6.4 * u, math.max(1, 1.6 * u), _dark);
    }
    for (final at in const [.03, .06, .41, .44]) {
      cypress(at * b.span, 14 * k);
    }
  }

  /// Cúpula de gajos gruesos, algo más ancha que su tambor.
  void _ribs(double cx, double base, double r, double h) {
    final high = h.roundToDouble(), foot = base.roundToDouble();
    for (var j = 0.0; j < high; j++) {
      final t = (j + .5) / high;
      final half = t < .3
          ? r * (.84 + .16 * math.sin(t / .3 * math.pi / 2))
          : r * math.sqrt(math.max(0, 1 - math.pow((t - .3) / .7, 1.8)));
      for (var i = -half.roundToDouble(); i <= half; i++) {
        final v = (i / math.max(1, half)).clamp(-1.0, 1.0);
        final gap = r > 5 && (math.asin(v) * 2.6 + 9.3) % 1 < .3;
        put(cx + i, foot - 1 - j, v > .5 || gap ? (.08, .08) : (.25, .22));
      }
    }
    rect(cx, foot - high - 3 * k, 1, 3 * k, (.98, .6));
  }

  /// Plaza de portales altos cubiertos de azulejo, con alminares y cúpulas.
  void _tiledPortal() {
    final u = _scale(66, share: 1), cx = (.775 * b.span).roundToDouble();
    final base = _ground;
    // Las cúpulas asoman detrás.
    for (final dx in const [-20.0, 20.0]) {
      _drum(cx + dx * u, base - 18 * u, 6 * u, 9 * u, side: _shade);
      _ribs(cx + dx * u, base - 27 * u, 7.4 * u, 12 * u);
    }
    // Alas de dos pisos de arcos.
    for (final dx in const [-37.0, 13.0]) {
      prism(cx + dx * u, base, 24 * u, 20 * u, _pale, _shade, part: .92);
      for (var i = 0; i < 3; i++) {
        for (final y in const [0.0, 9.6]) {
          _opening(
            cx + (dx + 1.6 + i * 7) * u,
            base - y * u,
            4.6 * u,
            7.4 * u,
            round: true,
          );
        }
      }
      rect(cx + dx * u, base - 9 * u, 22 * u, 1, (.5, .3));
    }
    // El portal, con su marco de azulejo.
    prism(cx - 14 * u, base, 29 * u, 41 * u, _pale, _dark, part: .9);
    final left = (cx - 14 * u).roundToDouble();
    final wide = (26 * u).roundToDouble(),
        top = (base - 41 * u).roundToDouble();
    if (k > .75) {
      for (var i = 0.0; i < wide - 3; i += 2) {
        rect(left + 1 + i, top + 2, 1, 2, (.25, .2));
      }
      for (var y = top + 6; y < base - 1; y += 3) {
        rect(left + 1, y, 2, 2, (.25, .2));
        rect(left + wide - 3, y, 2, 2, (.25, .2));
      }
    }
    // El arco apuntado, con una puerta al fondo.
    final arch = (8.4 * u).roundToDouble(), tall = (31 * u).roundToDouble();
    final middle = left + (wide / 2).roundToDouble();
    for (var j = 0.0; j < tall; j++) {
      final t = j / tall;
      final half = t < .58
          ? arch
          : arch * math.pow(1 - (t - .58) / .42, .62).toDouble();
      for (var i = -half.roundToDouble(); i < half; i++) {
        put(
          middle + i,
          base - 1 - j,
          i > half - 2 ? (.76, .4) : (t > .5 ? (.08, .1) : (.25, .2)),
        );
      }
    }
    _opening(middle - 3 * u, base, 6 * u, 11 * u, round: true);
    lampRect(middle - u, base - 16 * u, 2 * u, 3 * u, .5, .15);
    // Los alminares.
    for (final dx in const [-40.0, 40.0]) {
      final x = (cx + dx * u).roundToDouble();
      _drum(x, base, 2.8 * u, 42 * u, side: _dark);
      for (final y in const [9.0, 18.0, 27.0, 35.0]) {
        rect(x - 2.8 * u, base - y * u, 4 * u, math.max(1, 1.4 * u), _shade);
      }
      rect(x - 4 * u, base - 44 * u, 8.4 * u, 2.4 * u, _pale);
      rect(x - 4 * u, base - 42 * u, 8.4 * u, 1, _dark);
    }
  }

  // Hanói.

  /// Lago con una torrecilla en su isla y un puente rojo en arco.
  void _lakeTower() {
    final u = _scale(46), base = hy.toDouble();
    _hill(.2 * b.span, .5 * b.span, 11 * k, (.5, .2), seed: 36);
    for (final (at, h) in const [(.02, 15.0), (.07, 11.0), (.44, 16.0)]) {
      tree(at * b.span, h * k, Season.summer);
    }
    final x = (.17 * b.span).roundToDouble();
    for (var i = -13 * u; i <= 13 * u; i++) {
      final up = 3 * u * math.sqrt(1 - math.pow(i / (13.1 * u), 2));
      rect(x + i, base - up, 1, up + 1, (.25, .12));
    }
    for (final (w, h, y, n) in const [
      (16.0, 9.0, 2.0, 3),
      (12.0, 8.0, 11.0, 2),
      (7.0, 6.0, 19.0, 1),
    ]) {
      final left = x - w / 2 * u, at = base - y * u;
      final fw = prism(left, at, w * u, h * u, _pale, _shade, part: .84);
      final gap = fw / n;
      for (var i = 0; i < n; i++) {
        _opening(
          left + gap * (i + .5) - 1.5 * u,
          at - u,
          3 * u,
          (h - 3) * u,
          round: true,
        );
      }
    }
    _eaves(x, base - 24 * u, 5.4 * u, 4 * u, _dark);
    // El puente.
    final from = .27 * b.span, to = .43 * b.span;
    for (var i = from; i <= to; i++) {
      final t = (i - from) / (to - from);
      final y = base - (3 + math.sin(t * math.pi) * 6) * u;
      rect(i, y, 1, math.max(1, 1.6 * u), (.08, .1));
      rect(i, y - 3.4 * u, 1, 1, (.08, .1));
      final p = (i - from).floor() % math.max(3, (4 * u).round());
      if (p == 0) rect(i, y - 3.4 * u, 1, base - y + 3 * u, (.08, .1));
    }
  }

  /// Puerta de un templo antiguo, de dos alturas y tejados de puntas vueltas.
  void _scholarGate() {
    final u = _scale(56, share: 1), cx = (.885 * b.span).roundToDouble();
    _row(1010, .465, 1, (8, 11), (17, 29), (.94, .46), (.5, .22), busy: .6);
    final base = _ground;
    tree(cx - 22 * u, 24 * u, Season.summer);
    prism(cx - 17 * u, base, 34 * u, 15 * u, _pale, _shade, part: .86);
    _opening(cx - 5 * u, base, 8 * u, 11 * u, round: true);
    for (final dx in const [-14.0, 7.0]) {
      _opening(cx + dx * u, base, 5 * u, 8 * u, round: true);
    }
    rect(cx - 18 * u, base - 15 * u, 36 * u, math.max(1, 1.4 * u), (.25, .18));
    // El piso alto, con su ventana redonda.
    prism(cx - 11 * u, base - 16 * u, 22 * u, 10 * u, (.76, .4), _dark);
    for (final dx in const [-10.0, -5.6, 4.0, 9.0]) {
      rect(cx + dx * u, base - 25 * u, math.max(1, 1.4 * u), 9 * u, (.08, .07));
    }
    disc(cx - u, base - 20.4 * u, 3.4 * u, 3.4 * u, (.08, .07));
    b.surface = (dark: .96, nx: 0, ny: 0, lamp: .1, lit: 1);
    b.disc(cx - u, base - 20.4 * u, 2.2 * u, 2.2 * u, .96);
    _eaves(cx, base - 24 * u, 18 * u, 6 * u, _dark);
    prism(cx - 7 * u, base - 29 * u, 14 * u, 5 * u, (.76, .4), _dark);
    _eaves(cx, base - 32 * u, 14 * u, 8 * u, _dark);
    rect(cx - 6 * u, base - 41 * u, 12 * u, math.max(1, 1.2 * u), _pale);
  }

  // Seúl.

  /// Monte con su antena sobre los tejados bajos de las casas viejas.
  void _mastHill() {
    _grainy(() {
      for (final (at, half, h) in const [
        (.56, .26, 34.0),
        (.98, .3, 37.0),
        (.77, .28, 48.0),
      ]) {
        cone(
          at * b.span,
          half * b.span,
          math.min(_room * .5, h) * k,
          (.62, .28),
          blunt: 1.25,
          power: .85,
          snow: 1.6,
        );
      }
    });
    _far();
    final u = _scale(54), base = hy.toDouble();
    _hill(.2 * b.span, .3 * b.span, 25 * u, (.36, .15), round: 2, seed: 14);
    // Una antena cualquiera: caseta, mástil y luz.
    final x = (.2 * b.span).roundToDouble(), top = base - 24 * u;
    _drum(x, top + 2 * u, 1.6 * u, 12 * u, side: _shade);
    _drum(x, top - 10 * u, 3.4 * u, 3.6 * u, side: _dark);
    _stroke(x, top - 13 * u, x, top - 25 * u, (.08, .1));
    lampRect(x, top - 26 * u, 1, 1, .1, .05);
    final r = SceneRandom(1394);
    for (final y in const [6.0, 0.0]) {
      for (var at = y > 0 ? .03 : 0.0; at < .43; at += .085) {
        final cx = (at + r.range(.035, .045)) * b.span;
        prism(cx - 7 * u, base - y * u, 14 * u, 6 * u, _pale, _shade);
        for (final dx in const [-4.0, 0.0]) {
          lampRect(
            cx + dx * u,
            base - (y + 4) * u,
            2 * u,
            2.4 * u,
            .1,
            r.next(),
          );
        }
        _eaves(cx, base - (y + 4.6) * u, 9 * u, 5 * u, _dark);
      }
    }
  }

  /// Puerta de palacio: base de piedra con tres arcos y dos tejados de alas largas.
  void _palaceGate() {
    final u = _scale(60, share: 1), cx = (.775 * b.span).roundToDouble();
    final base = _ground;
    for (final dx in const [-37.0, 38.0]) {
      _rampart(cx + (dx - 7) * u, cx + (dx + 7) * u, base, 9 * u, (.76, .4));
    }
    // La base, algo más ancha abajo.
    final high = (16 * u).roundToDouble();
    for (var j = 0.0; j < high; j++) {
      final half = (32 - j / high * 2.6) * u;
      rect(cx - half, base - 1 - j, half * 1.84, 1, (.96, .5));
      rect(cx + half * .84, base - 1 - j, half * .16, 1, _dark);
    }
    if (k > .75) {
      for (var y = 4.0; y < 15; y += 4) {
        rect(cx - 31 * u, base - y * u, 56 * u, 1, (.76, .4));
      }
    }
    for (final (dx, w, h) in const [
      (-22.0, 8.0, 10.0),
      (-5.0, 10.0, 12.0),
      (13.0, 8.0, 10.0),
    ]) {
      _opening(cx + dx * u, base, w * u, h * u, round: true);
    }
    rect(cx - 31 * u, base - 18 * u, 62 * u, 2.4 * u, (.76, .42));
    rect(cx - 31 * u, base - 16 * u, 62 * u, 1, _dark);

    /// Piso de columnas bajo un tejado de alas vueltas y caballete claro.
    void hall(double y, double half, double wall, double roof, double rh) {
      final at = base - y * u;
      rect(cx - half * u, at - wall * u, half * 2 * u, wall * u, (.08, .08));
      final n = (half / 3).round();
      for (var i = 0; i <= n; i++) {
        final x = cx + (-half + i * half * 2 / n) * u;
        rect(x - .5, at - wall * u, math.max(1, 1.6 * u), wall * u, (.76, .42));
        if (i < n) {
          lampRect(
            x + 2.4 * u,
            at - wall * .7 * u,
            math.max(1, 1.8 * u),
            math.max(1, wall * .5 * u),
            .08,
            .1,
            on: .8,
          );
        }
      }
      _eaves(cx, at - (wall - 1.6) * u, roof * u, rh * u, _dark);
    }

    hall(18, 22, 7.5, 32, 8);
    hall(31, 17, 6, 27, 11);
    rect(cx - 12 * u, base - 47.6 * u, 24 * u, math.max(1, 1.6 * u), _pale);
    for (final dx in const [-12.6, 11.0]) {
      rect(cx + dx * u, base - 49 * u, math.max(1, 2 * u), 2.6 * u, _pale);
    }
  }

  // Zanzíbar.

  /// Palacio blanco de galerías con su torre, entre alminares y palmeras.
  void _verandas() {
    final u = _scale(62, share: 1), cx = (.815 * b.span).roundToDouble();
    _row(1883, .465, 1, (11, 15), (12, 20), (.94, .46), (.5, .22));
    final base = _ground;
    // El alminar, detrás.
    final far = (cx + 34 * u).roundToDouble();
    _drum(far, base, 2.6 * u, 34 * u, side: _shade);
    rect(far - 4 * u, base - 34 * u, 8.4 * u, math.max(1, 1.6 * u), _dark);
    _drum(far, base - 35 * u, 1.6 * u, 6 * u, side: _shade);
    _peak(far, base - 41 * u, 2.4 * u, 6 * u);
    // La torre del reloj.
    prism(cx - 5 * u, base - 26 * u, 11 * u, 21 * u, _pale, _dark, part: .74);
    final at = cx - 1.4 * u;
    disc(at, base - 41 * u, 2.6 * u, 2.6 * u, (.08, .1));
    lampRect(at - u, base - 42 * u, 2.4 * u, 2.4 * u, .96, .05);
    _opening(at - 1.8 * u, base - 30.4 * u, 4 * u, 6 * u, round: true);
    rect(cx - 6.4 * u, base - 48 * u, 14 * u, math.max(1, 1.5 * u), (.76, .4));
    _peak(cx + .4 * u, base - 48 * u, 6.6 * u, 9 * u);
    // Tres pisos de galerías con columnas finas, y el tejado que las cubre.
    final left = (cx - 28 * u).roundToDouble();
    final wide = (56 * u).roundToDouble();
    rect(left, base - 28 * u, wide, 28 * u, (.25, .16));
    for (var f = 0; f < 3; f++) {
      final y = base - f * 9 * u;
      for (var i = 1.0; i < 10; i++) {
        lampRect(
          left + (i * 5.5 + 1.4) * u,
          y - 6 * u,
          math.max(1, 1.6 * u),
          3.4 * u,
          .08,
          .08 + (i * 7 + f * 3) % 10 * .07,
        );
      }
      final n = k < .75 ? 6 : 11;
      for (var i = 0; i <= n; i++) {
        rect(
          (left + i * (wide - 1) / n).roundToDouble(),
          y - 9 * u,
          math.max(1, 1.2 * u),
          9 * u,
          i > n * .86 ? _shade : _pale,
        );
      }
      rect(left, y - 9.4 * u, wide, math.max(1, 1.6 * u), _pale);
      if (f > 0) rect(left, y - 2.4 * u, wide, 1, _pale);
    }
    final rows = (4 * u).roundToDouble();
    for (var j = 0.0; j < rows; j++) {
      final out = (2.4 - j / rows * 5) * u;
      rect(left - out, base - 28 * u - j, wide + out * 2, 1, (.25, .2));
    }
    for (final (dx, h) in const [(-34.0, 27.0), (30.0, 22.0)]) {
      palm(cx + dx * u, h * u);
    }
  }
}

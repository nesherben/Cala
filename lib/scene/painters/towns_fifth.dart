part of 'city_painter.dart';

/// Las que completan las cincuenta. Mismas normas que las demás: vistas desde el agua, con
/// los tonos de las casas y sin copiar ningún edificio al detalle.
extension FifthTowns on CityPainter {
  static const _pale = (.98, .56), _shade = (.5, .28), _dark = (.25, .16);

  void _stroke(double x, double y, double x2, double y2, Shade c) =>
      b.line(x, y, x2, y2, use(c, 0, 0));

  /// Cuerpo redondo: claro, y el costado de la derecha en sombra.
  void _drum(
    double cx,
    double base,
    double half,
    double h, {
    Shade lit = _pale,
    Shade side = _dark,
    double posts = 0,
  }) {
    final r = math.max(1.0, half.roundToDouble());
    final top = (base - h).roundToDouble(), foot = base.roundToDouble();
    for (var i = -r; i <= r; i++) {
      final v = i / r, c = v > .5 ? side : lit;
      final hole = posts > 0 && (math.asin(v) * posts + 9.25) % 1 < .5;
      rect(cx + i, top, 1, math.max(1, foot - top), hole ? (.2, .14) : c);
    }
  }

  /// Fachada con el piñón de frente, en pico.
  void _pointed(double x, double base, double w, double h, double up, Shade c) {
    final wide = w.roundToDouble(), left = x.roundToDouble();
    final foot = base.roundToDouble(), top = (base - h).roundToDouble();
    rect(left, top, wide, foot - top, c);
    final rise = up.roundToDouble();
    for (var j = 0.0; j <= rise; j++) {
      final half = wide / 2 * (1 - j / rise);
      final a = (left + wide / 2 - half).roundToDouble();
      final z = (left + wide / 2 + half).roundToDouble();
      rect(a, top - j, math.max(1, z - a), 1, c);
      rect(a - 1, top - j, math.max(1, k), 1, _dark);
      rect(z, top - j, math.max(1, k), 1, (.08, .06));
    }
  }

  // Viena.

  /// La noria vieja entre los árboles de un parque.
  void _oldWheel() {
    final u = _scale(52), cx = (.25 * b.span).roundToDouble();
    final cy = (hy - 24 * u).roundToDouble(), r = 18 * u;
    _hill(.2 * b.span, .4 * b.span, 8 * k, (.4, .16), seed: 51);
    for (final side in const [-1, 1]) {
      _stroke(cx, cy, cx + side * 10 * u, hy.toDouble(), (.08, .06));
      _stroke(cx + side, cy, cx + side * 11 * u, hy.toDouble(), (.25, .14));
    }
    final spokes = k < .75 ? 6 : 12;
    for (var i = 0; i < spokes; i++) {
      final a = i * math.pi * 2 / spokes;
      _stroke(cx, cy, cx + math.cos(a) * r, cy + math.sin(a) * r, (.76, .3));
    }
    final steps = (r * 8).ceil();
    for (var i = 0; i < steps; i++) {
      final a = i * math.pi * 2 / steps;
      put(cx + math.cos(a) * r, cy + math.sin(a) * r, (.08, .1));
      if (k > .75) {
        put(cx + math.cos(a) * r * .84, cy + math.sin(a) * r * .84, (.25, .16));
      }
    }
    // Las cabinas, siempre derechas.
    for (var i = 0; i < 10; i++) {
      final a = (i + .5) * math.pi / 5;
      final x = (cx + math.cos(a) * r * 1.07 - 1.5 * u).roundToDouble();
      final y = (cy + math.sin(a) * r * 1.07 - u).roundToDouble();
      rect(x, y, 3.6 * u, 3 * u, (.98, .5));
      rect(x, y, 3.6 * u, 1, (.25, .16));
      if (k > .75) lampRect(x + u, y + u, 1.4 * u, 1, .2, .1 + i * .02);
    }
    for (final (at, h) in const [
      (.05, 13.0),
      (.12, 10.0),
      (.18, 8.0),
      (.33, 9.0),
      (.39, 12.0),
      (.44, 10.0),
    ]) {
      tree(at * b.span, h * k, _land.season);
    }
  }

  /// Catedral de una sola aguja, altísima, y tejado de tejas en zigzag.
  void _zigzagRoof() {
    final u = _scale(80, share: 1), cx = (.79 * b.span).roundToDouble();
    _row(2210, .465, 1, (11, 15), (12, 17), (.76, .36), (.5, .22), roof: 4);
    final base = _ground;
    final left = (cx - 32 * u).roundToDouble();
    final wide = (44 * u).roundToDouble(), wall = 19 * u;
    face(left, base - wall, wide, wall, _pale);
    // El tejado, muy empinado, con las tejas claras y oscuras en zigzag.
    final high = (20 * u).roundToDouble(), top = (base - wall).roundToDouble();
    final step = math.max(1.0, (2 * u).roundToDouble());
    for (var j = 0.0; j < high; j++) {
      final inset = j / high * 3 * u;
      for (var i = inset.roundToDouble(); i < wide - inset; i++) {
        final bend = ((i ~/ step) % 8 - 4).abs();
        final light = ((j ~/ step) + bend) % 5 < 2;
        put(left + i, top - 1 - j, light ? (.76, .4) : (.2, .13));
      }
    }
    rect(left + 3 * u, top - high, wide - 6 * u, 1, (.96, .5));
    // Ventanales y contrafuertes con su pináculo.
    for (var i = 0; i < 5; i++) {
      final x = left + (3 + i * 8.4) * u;
      _opening(x + 2.4 * u, base - 2 * u, 3.4 * u, 12 * u, round: true);
      rect(x - u, base - wall, math.max(1, 1.8 * u), wall, _shade);
      _peak(x, base - wall, 1.3 * u, 6 * u, lit: _pale, dark: _dark);
    }
    // Las dos torres bajas de la fachada.
    for (final dx in const [-39.0, -31.0]) {
      prism(cx + dx * u, base, 6 * u, 32 * u, _pale, _shade);
      lampRect(cx + (dx + 1.6) * u, base - 27 * u, 1.6 * u, 5 * u, .05, .2);
      _peak(cx + (dx + 3) * u, base - 32 * u, 3.4 * u, 11 * u);
    }
    // La torre grande: cada cuerpo, más estrecho, y encima la aguja.
    final x = cx + 20 * u;
    for (final (half, from, tall) in const [
      (7.5, 0.0, 24.0),
      (6.0, 24.0, 14.0),
      (4.6, 38.0, 9.0),
    ]) {
      final at = base - from * u;
      prism(x - half * u, at, half * 2 * u, tall * u, _pale, _shade, part: .7);
      _opening(x - 2.6 * u, at - 3 * u, 3.4 * u, (tall - 6) * u, round: true);
      for (final side in const [-1, 1]) {
        _peak(x + side * (half - .8) * u, at - tall * u, 1.2 * u, 6 * u);
      }
    }
    _peak(x, base - 47 * u, 4 * u, 28 * u, lit: (.76, .46), dark: _dark);
    rect(x, base - 78 * u, 1, 4 * u, (.08, .2));
  }

  // Cracovia.

  /// Castillo sobre una loma baja en el recodo del río.
  void _riverCastle() {
    final u = _scale(52), top = hy - 11 * u;
    _hill(.23 * b.span, .27 * b.span, 14 * u, (.36, .15), round: 4, seed: 8);
    _rampart(.06 * b.span, .41 * b.span, top + 3 * u, 6 * u, (.76, .36));
    for (final (at, w, h) in const [(.12, 17.0, 11.0), (.25, 22.0, 13.0)]) {
      final x = at * b.span, y = top - 2 * u;
      final fw = prism(x, y, w * u, h * u, (.96, .5), _shade, rim: false);
      panes(x, y - h * u, fw, h * u, clear: 2);
      gable(x, y - h * u, w * u, 5 * u, (.25, .16), eaves: .4);
    }
    for (final (at, h, bulb) in const [
      (.09, 20.0, false),
      (.225, 25.0, true),
      (.375, 18.0, false),
    ]) {
      final x = (at * b.span).roundToDouble(), y = top - u;
      prism(x - 4 * u, y, 8 * u, h * u, _pale, _shade);
      lampRect(x - 2.4 * u, y - (h - 4) * u, 1.8 * u, 4 * u, .05, .2);
      if (bulb) {
        _cap(x, y - h * u, 4.4 * u, 5 * u, (.25, .2), (.08, .08));
        rect(x - u, y - (h + 8) * u, 2 * u, 3.4 * u, (.96, .5));
        _peak(x, y - (h + 8) * u, 1.6 * u, 6 * u);
      } else {
        _peak(x, y - h * u, 5 * u, 8 * u);
      }
    }
    for (final at in const [.03, .07, .43]) {
      tree(at * b.span, 9 * k, _land.season);
    }
  }

  /// La lonja de soportales y, detrás, la iglesia de dos torres desiguales.
  void _unevenTowers() {
    final u = _scale(76, share: 1), cx = (.78 * b.span).roundToDouble();
    _row(1257, .465, 1, (11, 15), (13, 19), (.94, .46), (.5, .22), roof: 4);
    final base = _ground;
    const brick = (.76, .42);
    // La iglesia, de ladrillo.
    prism(cx - 13 * u, base, 27 * u, 34 * u, brick, _dark, part: .8);
    _peak(cx, base - 34 * u, 13 * u, 11 * u, lit: brick, dark: brick);
    _opening(cx - 3 * u, base - 15 * u, 6 * u, 17 * u, round: true);
    for (final (dx, tall) in const [(-19.0, 50.0), (7.0, 41.0)]) {
      final x = cx + dx * u;
      final fw = prism(x, base, 12 * u, tall * u, brick, _dark, part: .72);
      for (var y = 18.0; y < tall - 6; y += 9) {
        _opening(x + fw / 2 - 1.6 * u, base - y * u, 3.4 * u, 6 * u);
      }
      rect(x - u, base - tall * u, 14 * u, math.max(1, 1.4 * u), _pale);
    }
    // La alta lleva una corona de agujas; la otra, un casco bajo.
    final a = cx - 13 * u, up = base - 50 * u;
    for (final dx in const [-5.0, 5.0]) {
      _peak(a + dx * u, up, 1.6 * u, 9 * u);
    }
    _peak(a, up, 4.4 * u, 22 * u);
    rect(a - 3 * u, up - 8 * u, 6 * u, math.max(1, 1.4 * u), (.96, .6));
    _cap(cx + 13 * u, base - 41 * u, 5.4 * u, 6 * u, (.25, .2), (.08, .08));
    rect(cx + 12 * u, base - 50 * u, 2.4 * u, 4 * u, _pale);
    _peak(cx + 13 * u, base - 50 * u, 1.8 * u, 4 * u);
    // La lonja.
    final x = cx - 34 * u;
    prism(x, base, 72 * u, 16 * u, _pale, _shade, part: .94);
    for (var i = 0; i < 9; i++) {
      _opening(x + (2 + i * 7.3) * u, base, 5 * u, 8 * u, round: true);
      rect(x + (1.4 + i * 7.3) * u, base - 19 * u, 4 * u, 3 * u, _pale);
    }
    rect(x, base - 10.4 * u, 67 * u, 1, _shade);
    for (var i = 0; i < 8; i++) {
      lampRect(
        x + (3.4 + i * 8) * u,
        base - 14 * u,
        1.8 * u,
        2.4 * u,
        .05,
        .1 + i * .06,
      );
    }
  }

  // Bergen.

  /// Montes que caen al fiordo y un pesquero.
  void _fjord() {
    _grainy(() {
      for (final (at, half, h) in const [
        (.38, .3, 34.0),
        (.05, .3, 46.0),
        (.72, .4, 44.0),
        (1.0, .3, 36.0),
      ]) {
        cone(
          at * b.span,
          half * b.span,
          math.min(_room * .5, h) * k,
          (.42, .18),
          blunt: 1.2,
          power: .9,
          snow: .86,
        );
      }
    });
    // En los pequeños, a la izquierda: ahí pasa el velero.
    final u = _scale(44), x = (k < .75 ? .1 : .2) * b.span, y = hy + 1.0;
    // El casco sube hacia la proa.
    for (var i = -15 * u; i <= 15 * u; i++) {
      final v = i / (15 * u), rise = v > 0 ? v * v * 4 * u : v * v * 1.4 * u;
      if (v < -.96) continue;
      rect(x + i, y - 5 * u - rise, 1, 5 * u + rise, (.08, .06));
      rect(x + i, y - 5 * u - rise, 1, math.max(1, u), (.96, .5));
    }
    prism(x - 9 * u, y - 5 * u, 9 * u, 8 * u, _pale, _shade);
    for (final dx in const [-7.4, -4.6]) {
      lampRect(x + dx * u, y - 11 * u, 1.8 * u, 2.4 * u, .05, .1);
    }
    _stroke(x + 4 * u, y - 5 * u, x + 4 * u, y - 23 * u, (.08, .08));
    _stroke(x + 4 * u, y - 20 * u, x + 13 * u, y - 9 * u, (.25, .16));
    _stroke(x + 4 * u, y - 22 * u, x - 13 * u, y - 7 * u, (.25, .16));
  }

  /// El muelle viejo: casas de tablas, muy juntas y acabadas en pico.
  void _woodenWharf() {
    final u = _scale(52, share: 1), base = _ground;
    // Más casas, sueltas por la ladera.
    _hill(.82 * b.span, .4 * b.span, 42 * u, (.36, .15), round: 3, seed: 58);
    final r = SceneRandom(1070);
    for (var i = 0; i < 13; i++) {
      final x = (.58 + i * .032 + r.range(0, .012)) * b.span;
      final y = base - r.range(20, 31) * u;
      prism(x, y, 6 * u, 4 * u, (.96, .46), _shade, rim: false);
      gable(x, y - 4 * u, 6 * u, 2.4 * u, (.25, .15), eaves: .2);
    }
    final w = .061 * b.span;
    const tones = [
      (.96, .5),
      (.5, .3),
      (.76, .4),
      (.25, .18),
      (.96, .5),
      (.5, .3),
      (.76, .4),
    ];
    for (final (i, tone) in tones.indexed) {
      final x = (.565 * b.span + i * w).roundToDouble();
      final wide = w.roundToDouble();
      final h = (i.isEven ? 17.0 : 19.0) * u;
      _pointed(x, base, wide, h, 9 * u, tone);
      // Las tablas.
      if (k > .75) {
        for (var p = 3.0; p < wide - 1; p += 3) {
          rect(x + p, base - h, 1, h, (tone.$1 * .84, tone.$2 * .86));
        }
      }
      rect(x + wide - 1, base - h, 1, h, (.08, .06));
      final off = tone.$1 < .3 ? .76 : .05;
      final glass = math.max(1.0, (2 * u).roundToDouble());
      for (var f = 0; f < 3; f++) {
        for (final at in f == 0 ? const [.68] : const [.22, .6]) {
          lampRect(
            (x + wide * at).roundToDouble(),
            base - (6.5 + f * 5.4) * u,
            glass,
            math.max(1, 3 * u),
            off,
            r.next(),
          );
        }
      }
      lampRect(
        x + wide / 2 - glass / 2,
        base - h - 4 * u,
        glass,
        math.max(1, 2.4 * u),
        off,
        r.next(),
      );
      rect(x + wide * .2, base - 6 * u, 3 * u, 6 * u, (
        off > .5 ? .76 : .08,
        .06,
      ));
    }
  }

  // Quebec.

  /// La otra orilla, nevada en invierno, con un campanario de chapa.
  void _farShore() {
    final u = _scale(46);
    _hill(.16 * b.span, .4 * b.span, 17 * k, (.44, .18), round: 3, seed: 61);
    _row(1608, 0, .46, (9, 13), (8, 12), (.95, .46), (.6, .24), roof: 5);
    final x = (.2 * b.span).roundToDouble(), base = hy.toDouble();
    prism(x - 4 * u, base, 20 * u, 13 * u, _pale, _shade, rim: false);
    gable(x - 4 * u, base - 13 * u, 20 * u, 6 * u, (.25, .16), eaves: .3);
    prism(x - 6 * u, base, 8 * u, 21 * u, _pale, _shade);
    lampRect(x - 4 * u, base - 18 * u, 1.8 * u, 4 * u, .05, .15);
    _peak(x - 2 * u, base - 21 * u, 4.4 * u, 15 * u);
    for (final at in const [.03, .1, .33, .41]) {
      pine(at * b.span, 11 * k);
    }
  }

  /// Hotel como un castillo de tejados altos, encima del acantilado.
  void _cliffChateau() {
    final u = _scale(72, share: 1), cx = (.79 * b.span).roundToDouble();
    final top = _ground - 21 * u;
    _hill(cx, .33 * b.span, 25 * u, (.3, .13), round: 5, seed: 16);
    _rampart(cx - 42 * u, cx + 42 * u, top + 2 * u, 4 * u, (.76, .36));

    /// Cuerpo con su tejado en cuña y buhardillas.
    void block(double dx, double w, double h, double roof) {
      final x = cx + dx * u, y = top - h * u;
      final fw = prism(x, top, w * u, h * u, _pale, _shade, part: .72);
      panes(x, y, fw, h * u, row: 5, column: 4, clear: 1.5, busy: .6);
      final rows = (roof * u).roundToDouble();
      for (var j = 0.0; j < rows; j++) {
        final inset = j / rows * w * .24 * u;
        final half = w * u - inset * 2;
        rect(x + inset, y - 1 - j, half * .68, 1, (.25, .2));
        rect(x + inset + half * .68, y - 1 - j, half * .32, 1, (.08, .07));
      }
      rect(x + w * .24 * u, y - rows - 1, w * .52 * u, 1, (.76, .4));
      for (var d = 3.0; d < w - 5; d += 5) {
        rect(x + d * u, y - 3.4 * u, math.max(1, 1.6 * u), 2.4 * u, _pale);
      }
    }

    block(-36, 17, 13, 9);
    block(18, 18, 12, 9);
    block(-20, 13, 18, 11);
    block(8, 12, 17, 11);
    block(-9, 19, 27, 15);
    for (final (dx, h) in const [(-37.0, 16.0), (37.0, 15.0)]) {
      _drum(cx + dx * u, top, 4 * u, h * u, side: _shade);
      _peak(cx + dx * u, top - h * u, 5 * u, 10 * u);
      lampRect(cx + (dx - 1) * u, top - (h - 4) * u, 1.6 * u, 3 * u, .05, .2);
    }
    rect(cx, top - 47 * u, 1, 6 * u, (.08, .2));
  }

  // La Habana.

  /// El faro y la fortaleza en la boca de la bahía.
  void _harborLight() {
    final u = _scale(52), base = hy.toDouble();
    _hill(.1 * b.span, .33 * b.span, 11 * u, (.36, .15), round: 3, seed: 26);
    // El baluarte, con las paredes en talud.
    final top = base - 18 * u;
    for (var y = top; y < base - 2 * u; y++) {
      final out = (y - top) * .28;
      final end = .3 * b.span + out;
      rect(0, y, end, 1, (.76, .38));
      rect(end * .72, y, end * .28, 1, (.25, .16));
    }
    _rampart(0, .3 * b.span, top + u, 2 * u, _pale);
    rect(0, top + 2 * u, .3 * b.span, 1, (.25, .16));
    // Hiladas de piedra y troneras.
    for (var j = 6.0; j < 15; j += 4) {
      rect(0, top + j * u, .215 * b.span, 1, _shade);
    }
    for (var at = .03; at < .2; at += .045) {
      lampRect(
        at * b.span,
        top + 3.4 * u,
        math.max(1, 1.8 * u),
        math.max(1, 1.8 * u),
        .08,
        .4,
      );
    }
    final box = (.3 * b.span - 3 * u).roundToDouble();
    _drum(box, top, 2.4 * u, 5 * u, side: _shade);
    _cap(box, top - 5 * u, 2.6 * u, 2.6 * u, _pale, _shade);
    final x = (.14 * b.span).roundToDouble();
    _drum(x, top, 4 * u, 21 * u, side: _shade);
    for (final y in const [7.0, 14.0]) {
      lampRect(x - 1.6 * u, top - y * u, 1.4 * u, 2.6 * u, .05, .3);
    }
    rect(x - 5 * u, top - 22 * u, 10.4 * u, math.max(1, 1.6 * u), (.08, .1));
    lampRect(x - 2.4 * u, top - 26 * u, 5 * u, 4 * u, .76, .05);
    _cap(x, top - 26 * u, 3.4 * u, 3.4 * u, (.25, .2), (.08, .08));
    for (final (at, h) in const [(.37, 18.0), (.41, 14.0)]) {
      palm(at * b.span, h * u);
    }
  }

  /// Palacio de soportales con su cúpula oscura, palmeras y un coche antiguo.
  void _arcadeDome() {
    final u = _scale(66, share: 1), cx = (.83 * b.span).roundToDouble();
    _row(1519, .465, 1, (12, 16), (17, 24), (.76, .38), (.5, .22), busy: .6);
    final base = _ground;
    prism(cx - 35 * u, base, 72 * u, 20 * u, _pale, _shade, part: .94);
    for (var i = 0; i < 10; i++) {
      final x = cx + (-33.4 + i * 6.7) * u;
      _opening(x, base, 4 * u, 8.4 * u, round: true);
      lampRect(x + u, base - 16 * u, 2 * u, 4 * u, .05, .1 + i * .07);
    }
    rect(cx - 35 * u, base - 10.6 * u, 67 * u, 1, (.25, .2));
    rect(cx - 36 * u, base - 20 * u, 70 * u, math.max(1, 1.4 * u), (.76, .4));
    prism(cx - 12 * u, base, 24 * u, 25 * u, _pale, _shade, part: .85);
    _columns(cx - 10.4 * u, base - 21 * u, 17 * u, 21 * u, 5, _pale);
    gable(cx - 12 * u, base - 25 * u, 24 * u, 4 * u, (.76, .24), eaves: .2);
    _drum(cx, base - 27 * u, 9 * u, 9 * u, posts: 3.2);
    _drum(cx, base - 36 * u, 10 * u, 2 * u);
    _cap(cx, base - 38 * u, 9.4 * u, 12 * u, (.25, .22), (.08, .08));
    _drum(cx, base - 49 * u, 2 * u, 5 * u);
    _peak(cx, base - 54 * u, 2.4 * u, 5 * u);
    for (final (dx, h) in const [(-27.0, 34.0), (25.0, 31.0), (32.0, 25.0)]) {
      palm(cx + dx * u, h * u);
    }
    _oldCar(cx - 21 * u, base + u, u);
  }

  /// Coche de los años cincuenta: morro largo, aletas y techo claro.
  void _oldCar(double x, double base, double u) {
    rect(x, base - 5 * u, 18 * u, 3.4 * u, (.08, .07));
    rect(x + 13 * u, base - 5.8 * u, 5 * u, u, (.08, .07));
    rect(x + 4 * u, base - 8 * u, 8 * u, 3 * u, _pale);
    lampRect(x + 5 * u, base - 7 * u, 2.6 * u, 1.8 * u, .25, .6);
    lampRect(x + 8.4 * u, base - 7 * u, 2.6 * u, 1.8 * u, .25, .6);
    rect(x, base - 3.4 * u, 18 * u, math.max(1, .8 * u), (.96, .5));
    disc(x + 3.6 * u, base - 1.4 * u, 1.7 * u, 1.7 * u, (.05, .05));
    disc(x + 14 * u, base - 1.4 * u, 1.7 * u, 1.7 * u, (.05, .05));
    lampRect(x - 1, base - 4.6 * u, math.max(1, u), math.max(1, u), .96, .1);
  }

  // Cartagena de Indias.

  /// Fortaleza de rampas sobre un cerro, con garitas.
  void _rampFort() {
    final u = _scale(50), base = hy.toDouble();
    _hill(.2 * b.span, .3 * b.span, 7 * u, (.36, .15), seed: 33);
    final cx = .2 * b.span;
    for (final (from, half, tall) in const [
      (3.0, 40.0, 9.0),
      (11.0, 28.0, 9.0),
      (19.0, 16.0, 9.0),
    ]) {
      final foot = base - from * u, rows = (tall * u).roundToDouble();
      for (var j = 0.0; j < rows; j++) {
        final w = (half - j / rows * 4) * u, a = cx - w, z = cx + w * .55;
        rect(a, foot - j - 1, z - a, 1, j > rows - 2 ? _pale : (.76, .4));
        rect(z, foot - j - 1, cx + w - z, 1, j > rows - 2 ? _shade : _dark);
      }
    }
    for (final (dx, y) in const [(-35.0, 12.0), (34.0, 12.0), (-22.0, 20.0)]) {
      final x = (cx + dx * u).roundToDouble();
      _drum(x, base - y * u, 1.8 * u, 4.4 * u, side: _shade);
      _cap(x, base - (y + 4.4) * u, 2.2 * u, 2.4 * u, _pale, _shade);
    }
    // La sombra de cada rampa, y las troneras.
    for (final (y, half) in const [(11.0, 27.0), (19.0, 15.0)]) {
      rect(cx - half * u, base - y * u, half * 1.5 * u, 1, _dark);
      for (var i = -half + 4; i < half * .5; i += 7) {
        lampRect(
          cx + i * u,
          base - (y - 4) * u,
          math.max(1, 1.6 * u),
          math.max(1, 1.6 * u),
          .08,
          .4,
        );
      }
    }
    _opening(cx - 7 * u, base - 3 * u, 4.6 * u, 6.4 * u, round: true);
    prism(cx - 6 * u, base - 28 * u, 11 * u, 6 * u, _pale, _shade);
    rect(cx, base - 48 * u, 1, 14 * u, (.08, .08));
    rect(cx + 1, base - 48 * u, 8 * u, 1.6 * u, _pale);
    rect(cx + 1, base - 46.4 * u, 8 * u, 1.6 * u, (.08, .1));
    rect(cx + 1, base - 44.8 * u, 8 * u, 1.6 * u, _pale);
    for (final (at, h) in const [(.02, 20.0), (.41, 22.0), (.44, 16.0)]) {
      palm(at * b.span, h * u);
    }
  }

  /// Puerta de la muralla con la torre del reloj, y una cúpula detrás.
  void _clockGate() {
    final u = _scale(66, share: 1), cx = (.825 * b.span).roundToDouble();
    _row(1533, .465, 1, (12, 16), (14, 20), (.95, .48), (.5, .22), roof: 3);
    final base = _ground;
    // La cúpula de la catedral, a la derecha.
    final far = cx + 24 * u;
    prism(far - 7 * u, base, 15 * u, 28 * u, _pale, _shade);
    _opening(far - 4 * u, base - 18 * u, 4 * u, 7 * u, round: true);
    _cap(far, base - 28 * u, 7.4 * u, 9 * u, (.25, .2), (.08, .08));
    _drum(far, base - 36 * u, 1.6 * u, 4 * u, side: _shade);
    _peak(far, base - 40 * u, 2 * u, 5 * u);
    // La muralla y su puerta de tres arcos.
    _rampart(.665 * b.span, b.width.toDouble(), base, 11 * u, (.76, .38));
    rect(.665 * b.span, base - 11 * u, b.width * .4, 1, _dark);
    prism(cx - 15 * u, base, 31 * u, 17 * u, _pale, _shade, part: .92);
    for (final (dx, w, h) in const [
      (-12.0, 6.0, 9.0),
      (-3.6, 7.4, 12.0),
      (6.0, 6.0, 9.0),
    ]) {
      _opening(cx + dx * u, base, w * u, h * u, round: true);
    }
    rect(cx - 16 * u, base - 17.6 * u, 32 * u, math.max(1, 1.6 * u), (.25, .2));
    prism(cx - 7 * u, base - 17 * u, 14 * u, 15 * u, _pale, _shade, part: .74);
    final face0 = cx - 2 * u;
    disc(face0, base - 25 * u, 3.4 * u, 3.4 * u, (.08, .1));
    b.surface = (dark: .96, nx: 0, ny: 0, lamp: .05, lit: 1);
    b.disc(face0, base - 25 * u, 2.4 * u, 2.4 * u, .96);
    rect(face0, base - 26.6 * u, 1, 2 * u, (.05, .05));
    rect(cx - 8 * u, base - 32.6 * u, 16 * u, math.max(1, 1.4 * u), (.25, .2));
    prism(cx - 5 * u, base - 32 * u, 10 * u, 10 * u, _pale, _shade, part: .72);
    _opening(cx - 3.4 * u, base - 33.4 * u, 4 * u, 7 * u, round: true);
    _peak(cx, base - 42 * u, 6 * u, 15 * u);
    rect(cx, base - 60 * u, 1, 4 * u, (.08, .2));
    for (final (dx, h) in const [(-23.0, 27.0), (35.0, 23.0)]) {
      palm(cx + dx * u, h * u);
    }
  }
}

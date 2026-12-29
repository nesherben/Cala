import 'dart:math' as math;

import '../../domain/landscape.dart';
import '../noise.dart';
import '../scene_params.dart';
import 'land_brush.dart';
import 'land_plan.dart';

part 'towns_fifth.dart';
part 'towns_sixth.dart';
part 'towns.dart';
part 'towns_fourth.dart';
part 'towns_front.dart';
part 'towns_more.dart';
part 'towns_third.dart';

/// Ciudad: un perfil lejano, los edificios del centro, las casas del muelle y, según lo
/// que haya, un puente sobre el río o las grúas del puerto.
class CityPainter extends LandBrush {
  CityPainter(super.b, super.noise);

  Landscape get _land => b.land;

  /// Si lo construido lleva los mismos tonos limpios que las casas. Se apaga en lo que tiene
  /// grano propio, como los montes, y en las casas mismas.
  bool _clean = false;

  /// Los tonos de una casa: hueco, tejado, sombra, costado y pared a la luz. Los de en medio
  /// salen punteados, y junto a ellas parecen de otro dibujo.
  static const _steps = [.05, .25, .5, .76, .96];

  /// El tono limpio más cercano.
  static double _step(double tone) =>
      _steps.reduce((a, b) => (a - tone).abs() <= (b - tone).abs() ? a : b);

  /// Tira de cada tono hacia el limpio, pero entre dos deja un degradado: si no, las sombras
  /// salen cortadas a cuchillo y las del resto de la escena son suaves.
  static double _ease(double tone) {
    if (tone <= _steps.first || tone >= _steps.last) return tone;
    final i = _steps.lastIndexWhere((s) => s <= tone);
    final a = _steps[i], b = _steps[i + 1];
    return a + (b - a) * smoothstep(.22, .78, (tone - a) / (b - a));
  }

  @override
  double use(Shade c, double nx, double ny) =>
      super.use(_clean ? (_ease(c.$1), _dusk(c.$2)) : c, nx, ny);

  /// Lo mismo de noche, con las tintas de entonces: la fachada principal, iluminada; las
  /// casas, un tono por debajo; los costados, como el cielo, y los tejados, en silueta.
  static double _dusk(double tone) {
    const inks = [.05, .25, .5, .71];
    // Entre qué tonos se pasa de una tinta a la siguiente.
    const from = [.17, .33, .525], to = [.2, .38, .56];
    if (tone >= inks.last) return tone;
    for (var i = 2; i >= 0; i--) {
      if (tone > from[i]) {
        return inks[i] +
            (inks[i + 1] - inks[i]) * smoothstep(from[i], to[i], tone);
      }
    }
    return math.min(tone, inks.first);
  }

  @override
  void lampRect(
    num x,
    num y,
    num w,
    num h,
    double off,
    double when, {
    double on = 1,
  }) => super.lampRect(
    x,
    y,
    w,
    h,
    // Los cristales, tan oscuros como los de las casas.
    !_clean
        ? off
        : off < .45
        ? .05
        : _step(off),
    when,
    on: on,
  );

  /// Un vano abierto en un muro grueso: la jamba de la izquierda en sombra, la de la derecha a
  /// la luz, y dentro la penumbra se aclara hacia el suelo. [round] lo remata en arco.
  void _opening(
    double x,
    double base,
    double w,
    double h, {
    bool round = false,
  }) {
    final left = x.roundToDouble(), wide = math.max(2.0, w.roundToDouble());
    final tall = h.roundToDouble(), foot = base.roundToDouble();
    final r = round ? wide / 2 : 0.0,
        jamb = math.max(1.0, (wide * .16).roundToDouble());
    for (var j = 0.0; j < tall; j++) {
      final bend = j < r
          ? r - math.sqrt(math.max(0, r * r - (r - j) * (r - j)))
          : 0;
      final inset = bend.round(), t = j / tall;
      for (var i = inset + 0.0; i < wide - inset; i++) {
        final deep = .1 + math.pow(t, 1.5) * .42, glow = .06 + t * t * .36;
        put(
          left + i,
          foot - tall + j,
          i < jamb + inset && j > 0
              ? (.2 + t * .1, .1 + t * .1)
              : i >= wide - inset - 1 && j >= r
              ? (.76, .36)
              : (deep, glow),
        );
      }
    }
  }

  /// Sombra que cae bajo una cornisa y se deshace hacia abajo.
  void _underShade(double x, double y, double w, double deep, Shade c) {
    for (var j = 0.0; j < deep; j++) {
      final t = .62 + .38 * (j / deep);
      rect(x, y + j, w, 1, (c.$1 * t, c.$2 * t));
    }
  }

  void _grainy(void Function() draw) {
    final before = _clean;
    _clean = false;
    draw();
    _clean = before;
  }

  /// Sitio que queda por encima del horizonte, en unidades.
  double get _room => hy / k;

  void paint() {
    _clean = _land.town != null;
    switch (_land.town) {
      case null:
        _far();
        _land.coast ? _port() : _bridge();
        _towers();
        _quay();
        _landmark();
      case Town.paris:
        _far();
        // En la otra orilla, tras el puente: entre los tejados no se le veían las patas.
        _ironTower();
        _stoneBridge();
        _terraces(deep: true);
        _terraces(deep: false);
        _quay();
      case Town.newYork:
        _far();
        _archedBridge();
        _skyline();
        _quay();
        _torch();
      case Town.tokyo:
        // El volcán nevado, tras la bruma, y la ciudad más baja para que se vea.
        _grainy(
          () => cone(
            b.span * .27,
            b.span * .36,
            math.min(_room * .5, 55) * k,
            (.5, .27),
            blunt: 1.2,
            power: 1.35,
            crater: 2,
            snow: .56,
          ),
        );
        _far();
        _bulletTrain();
        _towers(peak: k < .75 ? 24 : 40);
        _latticeTower();
        _signs();
        _quay();
        _landmark(LandStyle.asia);
      case Town.london:
        _far();
        _towerBridge();
        _terraces(deep: true);
        _clockTower();
        _quay();
      case Town.cairo:
        _pyramids();
        _oldCairo();
        _quay();
      case Town.rome:
        _basilica();
        _stoneBridge();
        _row(753, .47, 1, (11, 17), (15, 25), (.66, .28), (.46, .18), roof: 3);
        _arena();
        _quay();
      case Town.sanFrancisco:
        _greatBridge();
        _steepStreets();
        _quay();
      case Town.rio:
        _sugarPeak();
        _bayFront();
        _quay();
      case Town.venice:
        _lagoon();
        _palaces();
        _quay();
      case Town.istanbul:
        _hillTower();
        _domes();
        _quay();
      case Town.moscow:
        _far();
        _redWall();
        _bulbs();
        _quay();
      case Town.athens:
        _far();
        _hill(.16 * b.span, 80 * k, math.min(24, _room * .28) * k, (
          .58,
          .24,
        ), seed: 19);
        _row(1896, 0, .46, (8, 13), (7, 12), (.95, .44), (.64, .26));
        _temple();
        _quay();
      case Town.beijing:
        _ridgeWall();
        _row(1420, .465, 1, (12, 18), (11, 17), (.6, .26), (.46, .19), roof: 3);
        _quay();
        _roundTemple();
      case Town.amsterdam:
        _mill();
        _gables();
        _quay();
      case Town.barcelona:
        _harborHill();
        _needles();
        _quay();
      case Town.berlin:
        _greenDomes();
        _columnGate();
        _quay();
      case Town.prague:
        _statueBridge();
        _castleHill();
        _quay();
      case Town.madrid:
        _sierra();
        _archGate();
        _quay();
      case Town.lisbon:
        _riverTower();
        _tiledHill();
        _quay();
      case Town.hongKong:
        _junk();
        _slimTowers();
        _quay();
      case Town.bangkok:
        _longBoat();
        _porcelain();
        _quay();
      case Town.kyoto:
        _waterGate();
        _woodedPagoda();
        _quay();
      case Town.jerusalem:
        _oliveHill();
        _goldenDome();
        _quay();
      case Town.dubai:
        _far();
        _dhow();
        _windTowers();
        _quay();
      case Town.capeTown:
        _lionHill();
        _flatMountain();
        _quay();
      case Town.seville:
        _riverKeep();
        _quay();
        _bellTower();
      case Town.granada:
        _snowRange();
        _redPalace();
        _quay();
      case Town.florence:
        _houseBridge();
        _ribbedDome();
        _quay();
      case Town.budapest:
        _chainBridge();
        _quay();
        _riverPalace();
      case Town.edinburgh:
        _far();
        _saltHill();
        _rockCastle();
        _quay();
      case Town.copenhagen:
        _far();
        _twistedSpire();
        _quay();
        _harborRow();
      case Town.lucerne:
        _roofedBridge();
        _twinSpires();
        _quay();
      case Town.agra:
        _far();
        _riverFort();
        _quay();
        _whiteTomb();
      case Town.marrakech:
        _atlas();
        _quay();
        _squareMinaret();
      case Town.mexicoCity:
        _twoVolcanoes();
        _quay();
        _twinBells();
      case Town.sydney:
        _far();
        _halfSails();
        _ironArch();
        _quay();
      case Town.washington:
        _far();
        _whiteObelisk();
        _quay();
        _greatDome();
      case Town.vienna:
        _far();
        _oldWheel();
        _quay();
        _zigzagRoof();
      case Town.krakow:
        _far();
        _riverCastle();
        _quay();
        _unevenTowers();
      case Town.bergen:
        _fjord();
        _quay();
        _woodenWharf();
      case Town.quebec:
        _farShore();
        _cliffChateau();
        _quay();
      case Town.havana:
        _far();
        _harborLight();
        _quay();
        _arcadeDome();
      case Town.cartagena:
        _far();
        _rampFort();
        _quay();
        _clockGate();
      case Town.cusco:
        _stoneSteps();
        _quay();
        _incaSquare();
      case Town.buenosAires:
        _far();
        _ironFerry();
        _quay();
        _avenue();
      case Town.kathmandu:
        _highPeaks();
        _quay();
        _greatStupa();
      case Town.samarkand:
        _bluedome();
        _quay();
        _tiledPortal();
      case Town.hanoi:
        _lakeTower();
        _quay();
        _scholarGate();
      case Town.seoul:
        _mastHill();
        _quay();
        _palaceGate();
      case Town.zanzibar:
        _far();
        _dhow();
        _quay();
        _verandas();
    }
    _clean = false;
    final roomy = k >= .6;
    // Lo grande se asienta como las casas: pie desigual, matas y sombra a la derecha.
    if (_footprint case (final at, final wide)? when roomy) {
      settle((at - wide / 2) * b.span, wide * b.span, floor(at * b.span) + k);
    }
    final town = _land.town;
    for (final (i, (h, always)) in housesOf(_land).indexed) {
      if (!roomy && !always) continue;
      town != null && roomy ? _front(town, i, h) : house(h);
    }
    if (town != null) return _planting(town);
    for (final (at, size) in const [(.648, 19.0), (.49, 13.0), (.995, 11.0)]) {
      if (at == .648) {
        cypress(at * b.span, size * k);
      } else {
        tree(at * b.span, size * k, _land.season);
      }
    }
  }

  /// Centro y ancho de lo que llega hasta el muelle, en partes del ancho.
  (double, double)? get _footprint => switch (_land.town) {
    Town.moscow => (.8, .24),
    Town.beijing => (.79, .26),
    Town.barcelona => (.79, .21),
    Town.berlin => (.8, .24),
    Town.madrid => (.82, .28),
    Town.bangkok => (.82, .18),
    _ => null,
  };

  /// Lo más lejano, casi del color del cielo.
  void _far() => _grainy(_haze);

  void _haze() {
    final r = SceneRandom(313);
    // Donde manda otra cosa, un perfil bajo.
    final low = _land.town != null;
    final tall = low
        ? 5.0
        : _land.size > 3
        ? 24.0
        : 14.0;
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
  void _towers({double? peak}) {
    final r = SceneRandom(2718);
    final small = k < .75;
    // De noche, en los más pequeños, oscuras: con el tono del cielo solo quedaban las ventanas.
    final dim = k < .6 ? .4 : 1.0;
    final most = peak ?? (_land.size > 3 ? 88.0 : 46.0);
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
          (deep ? 1.0 : .62) * most * (.42 + heart * .4 + lift * .3),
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
      // En los widgets de una ciudad con nombre, la antena tapaba el sol y la luna.
      if (_land.town != null && k < .75) return;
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
    if (_land.style == LandStyle.america || _land.size > 3) {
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
      _stoneArches(end, deck, stone);
    }
    _deck(end, deck);
  }

  void _stoneBridge() {
    final end = b.span * .47, deck = hy - 9 * k;
    _stoneArches(end, deck, (.58, .33));
    _deck(end, deck);
  }

  void _stoneArches(double end, double deck, Shade stone) {
    {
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
  }

  /// El tablero, con sus farolas.
  void _deck(double end, double deck) {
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
  void _landmark([LandStyle? style]) {
    final x = b.span * .885, base = floor(x) + k;
    double tall(double wanted) => math.min(wanted, _room * .72) * k;
    const pale = (.92, .52), side = (.5, .27), dark = (.24, .1);
    switch (style ?? _land.style) {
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

  /// Manzanas de pisos claros, todas de parecida altura y con el tejado gris.
  void _terraces({required bool deep}) {
    final r = SceneRandom(deep ? 1853 : 1870), small = k < .75;
    for (var at = deep ? .46 : .5; at < 1.0;) {
      final w = r.range(14, 21) * (small ? 1.3 : 1);
      final h = math.min(_room * .5, (deep ? 31 : 20) + r.range(-2, 4));
      final x = at * b.span, top = hy - h * k;
      final fw = prism(
        x,
        hy.toDouble(),
        w * k,
        h * k,
        (deep ? .62 : .8, deep ? .28 : .36),
        (deep ? .42 : .52, deep ? .19 : .23),
        rim: false,
      );
      panes(x, top, fw, h * k, row: 7, column: 4, glass: .4, busy: .6);
      // Tejado abuhardillado: sube un poco metido y acaba plano.
      for (var j = 0.0; j < 5 * k; j++) {
        final inset = (1 - j / (5 * k)) * 1.6 * k;
        rect(x + inset, top - 5 * k + j, w * k - inset * 2, 1, (
          .25,
          .15,
        ), ny: .1);
      }
      if (!small) {
        rect(x + w * .22 * k, top - 8 * k, 2 * k, 3.4 * k, (.5, .22), nx: -.1);
        rect(x + w * .7 * k, top - 7.4 * k, 1.6 * k, 3 * k, (.44, .2), nx: -.1);
      }
      at += w * k / b.span;
    }
  }

  /// Torre de hierro sobre los tejados: cuatro patas que se juntan, dos plataformas y aguja.
  void _ironTower() {
    final cx = (b.span * .392).roundToDouble(), base = hy - 7.0 * k;
    final h = math.min(_room * (k < .75 ? .56 : .62), 62) * k, top = base - h;
    const iron = (.25, .26), shade = (.12, .15);
    for (var j = 0.0; j < h; j++) {
      final t = j / h;
      final half = math.max(.6, (.8 + 14.5 * math.pow(t, 2.2)) * k);
      // Entre las patas se ve el cielo; abajo, el hueco acaba en arco.
      final gap = t < .5
          ? 0.0
          : t < .74
          ? half * (t - .5) * 2.2
          : t < .79
          ? 0.0
          : half * .72 * math.sqrt(math.min(1, (t - .79) / .1));
      for (var i = -half; i <= half; i++) {
        if (i.abs() < gap) continue;
        // Celosía suelta, sin rejilla: un hueco de cada tantos.
        final web =
            half > 2.4 && ((i + j).floor() % 4 == 0) && i.abs() < half - 1;
        put(
          cx + i,
          top + j,
          web ? (.56, .24) : (i > 0 ? shade : iron),
          nx: i / half * .16,
        );
      }
    }
    for (final (t, wide) in const [(.13, 1.9), (.49, 4.6), (.76, 9.0)]) {
      rect(cx - wide * k, top + t * h, wide * 2 * k + 1, math.max(1, 1.7 * k), (
        .46,
        .25,
      ), ny: .1);
      // Sus luces, sueltas y nuestras.
      for (var i = -wide + 1; i < wide; i += 2.6) {
        lampRect(
          cx + i * k,
          top + t * h,
          1,
          1,
          .5,
          .22 + (i.abs() % 3) * .05,
          on: .95,
        );
      }
    }
    lampRect(cx - .5, top - 1.6 * k, 1.4, 1.6 * k, .3, .2);
  }

  /// Puente colgante con torres de piedra y dos arcos en punta.
  void _archedBridge() {
    final end = b.span * .47, deck = hy - 9 * k;
    const stone = (.33, .3), side = (.18, .18);
    final up = math.min(37.0, _room * .5) * k;
    double cable(double t) {
      final u = t < .215
          ? (.215 - t) / .16
          : t < .385
          ? (1 - ((t - .3) / .085).abs()) * .96
          : (t - .385) / .1;
      final c = u.clamp(0.0, 1.0);
      return hy - up + 2 * k + (up - 13 * k) * c * (2 - c);
    }

    for (var x = 0.0; x < end; x++) {
      final y = cable(x / b.span);
      put(x, y, (.2, .2));
      if (x.floor() % math.max(3, (5 * k).round()) == 0) {
        rect(x, y, 1, math.max(1, deck - y), (.44, .21));
      }
    }
    for (final at in const [.215, .385]) {
      final x = at * b.span - 4.5 * k;
      rect(x, hy - up, 9 * k, up, stone, nx: -.1);
      rect(x + 6.6 * k, hy - up, 2.4 * k, up, side, nx: .2);
      rect(x - k, hy - up - k, 11 * k, 2 * k, (.6, .33), ny: .1);
      // Los dos arcos, por los que se ve el cielo de detrás algo apagado.
      for (final i in const [1.6, 5.2]) {
        for (var j = 0.0; j < up - 17 * k; j++) {
          final half = math.min(1.1, j / k * .35 + .2) * k;
          rect(x + (i + 1.1) * k - half, hy - up + 6 * k + j, half * 2, 1, (
            .74,
            .12,
          ));
        }
      }
      lampRect(x + 4 * k, hy - up - 2.6 * k, 1.4, 1.4, .3, .3);
    }
    _deck(end, deck);
  }

  /// La figura de la antorcha en su islote, a la entrada del puerto: oscura contra el cielo
  /// de día y encendida desde abajo por la noche.
  void _torch() {
    final x = (b.span * .095).roundToDouble();
    final c = math.min(math.max(.72, k), _room * k * .62 / 47);
    final base = hy + 1.0;
    const pale = (.3, .66), dim = (.08, .4), stone = (.62, .42);
    // Una franja centrada, clara a la izquierda; [y] y [tall], desde el agua.
    void slab(double y, double tall, double half, Shade lit, Shade dark) {
      for (var j = 0.0; j < tall * c; j++) {
        for (var i = -half * c; i <= half * c; i++) {
          put(x + i, base - y * c + j, i > half * c * .25 ? dark : lit);
        }
      }
    }

    slab(3, 3, 11, (.3, .16), (.2, .1));
    slab(6, 3, 7.5, stone, (.36, .2));
    slab(14, 8, 4.4, stone, (.36, .2));
    slab(15, 1.2, 5.2, (.76, .46), (.5, .28));
    // El manto: cae recto y se abre abajo, con algún pliegue.
    for (var j = 0.0; j < 17 * c; j++) {
      final t = j / (17 * c), half = (2.1 + t * 1.9) * c;
      for (var i = -half; i <= half; i++) {
        final fold = (i / c + t * 2).floor() % 3 == 0 && t > .3;
        put(x + i, base - 32 * c + j, i > half * .2 || fold ? dim : pale);
      }
    }
    // La cabeza, con su corona de puntas.
    slab(36, 4, 1.3, pale, dim);
    for (final (dx, dy) in const [(-3.0, 37.0), (0.0, 39.0), (3.0, 37.0)]) {
      for (var t = 0.0; t <= 1; t += .2) {
        put(x + dx * t * c, base - (36 + (dy - 36) * t) * c, pale);
      }
    }
    // El brazo en alto y la tablilla en el otro.
    for (var t = 0.0; t <= 1; t += .04) {
      rect(
        x - (1.6 + t * 2.6) * c,
        base - (31 + t * 11) * c,
        math.max(1, 1.5 * c),
        1,
        pale,
      );
    }
    rect(x + 2 * c, base - 29 * c, 2.4 * c, 4.4 * c, dim);
    rect(x - 5.4 * c, base - 43 * c, 3.4 * c, math.max(1, c), dim);
    lampRect(x - 4.8 * c, base - 46 * c, 2.2 * c, 3 * c, .96, .12);
  }

  /// Rascacielos con sitio entre ellos, cada uno con su remate, sobre una fila más baja.
  void _skyline() {
    final small = k < .75, r = SceneRandom(1931);
    // Encogen todos a la vez: así conservan el perfil en cualquier formato.
    final fit = math.min(1.0, _room * (small ? .56 : .8) / 80);
    double tall(double wanted) => wanted * fit;
    // Los de atrás, casi del color del aire.
    for (var at = .47; at < 1.0;) {
      final w = r.range(9, 15) * (small ? 1.5 : 1);
      final h = tall(r.range(22, 38) + 12 * (1 - (at - .74).abs() * 3));
      final fw = prism(
        at * b.span,
        hy.toDouble(),
        w * k,
        h * k,
        (.56, .22),
        (.46, .17),
        rim: false,
      );
      if (!small) {
        panes(at * b.span, hy - h * k, fw, h * k, row: 9, glass: .44, busy: .4);
      }
      at += (w + r.range(0, 3)) * k / b.span;
    }

    // Cuerpos escalonados: ancho y hasta dónde sube cada uno. Devuelve la altura.
    double steps(double at, double up, List<(double, double)> parts) {
      final x = at * b.span, h = tall(up) * k;
      for (final (w0, part) in parts) {
        final w = w0 * k * (small ? 1.25 : 1), left = x - w / 2;
        final fw = prism(
          left,
          hy.toDouble(),
          w,
          h * part,
          (.86, .36),
          (.34, .15),
        );
        panes(left, hy - h * part, fw, h * part, row: 6, glass: .4, busy: .7);
      }
      return hy - h;
    }

    // Macizo, de azotea plana y con su depósito de agua.
    final low = steps(.53, 44, const [(16, 1)]), tank = .525 * b.span;
    rect(tank - 2 * k, low - 6 * k, 4.4 * k, 4 * k, (.26, .13));
    rect(tank - k, low - 7.4 * k, 2.4 * k, 1.4 * k, (.2, .1));
    for (final dx in const [-1.6, 1.4]) {
      rect(tank + dx * k, low - 2 * k, 1, 2 * k, (.2, .1));
    }

    // El de la corona de arcos: se afila hasta la aguja.
    final crown = steps(.65, 56, const [(10, 1), (15, .8), (20, .42)]);
    final cx = (.65 * b.span).roundToDouble(), rise = 16 * k * fit;
    for (var j = 0.0; j < rise; j++) {
      final t = j / rise, half = 4.6 * k * math.pow(t, 1.7);
      for (var i = -half; i <= half; i++) {
        final arch = ((j + i * i / (3 * k)) / k).floor() % 4 == 0 && t > .35;
        put(
          cx + i,
          crown - rise + j,
          arch || i > half * .3 ? (.3, .2) : (.94, .6),
        );
      }
    }
    rect(cx, crown - rise - 7 * k * fit, 1, 8 * k * fit, (.24, .3));

    // El más alto, con su mástil.
    final top = steps(.8, 80, const [(7, 1), (12, .93), (18, .8), (26, .4)]);
    final mast = (.8 * b.span).roundToDouble();
    rect(mast - k, top - 3 * k, 2.4 * k, 3 * k, (.5, .3));
    final needle = 13 * k * fit;
    rect(mast, top - needle, math.max(1, .9 * k), needle, (.2, .3));
    lampRect(mast, top - needle, 1.2, 1.2, .3, .1);

    // Y uno de tejado en punta, al borde.
    final roof = steps(.935, 50, const [(14, 1), (19, .6)]);
    final rx = .935 * b.span;
    for (var j = 0.0; j < 9 * k; j++) {
      final half = j / (9 * k) * 7 * k;
      rect(rx - half, roof - 9 * k + j, half * 1.3, 1, (.44, .28));
      rect(rx + half * .3, roof - 9 * k + j, half * .7, 1, (.22, .14));
    }
  }

  /// Rótulos verticales entre las torres, que de noche se encienden.
  void _signs() {
    if (k < .6) return;
    for (final (i, (at, up, tall)) in const [
      (.535, 27.0, 13.0),
      (.615, 34.0, 16.0),
      (.765, 30.0, 14.0),
      (.835, 24.0, 10.0),
    ].indexed) {
      final x = at * b.span, y = hy - up * k;
      rect(x - .5 * k, y - .5 * k, 3.4 * k, (tall + 1) * k, (.22, .1));
      for (var j = 0.0; j < tall - 1; j += 3) {
        lampRect(
          x,
          y + (j + .4) * k,
          2.2 * k,
          2 * k,
          i.isEven ? .74 : .5,
          .16 + i * .05,
          on: .9,
        );
      }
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

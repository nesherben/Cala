part of 'city_painter.dart';

enum _Roof {
  mansard,
  cornice,
  tiles,
  eaves,
  bell,
  peak,
  dome,
  battlement,
  wave,
}

enum _Panes { plain, balcony, arched, lattice, bay, shutters }

enum _Foot { door, arcade, shop, steps, gate }

/// Cómo son las casas de cada ciudad.
typedef _Style = ({_Roof roof, _Panes panes, _Foot foot, Shade front});

/// Lo que cada ciudad tiene junto al muelle, dibujado para ella: ni casas ni árboles se
/// comparten con el resto de paisajes.
extension TownFronts on CityPainter {
  static const _white = (.96, .54), _soft = (.76, .4), _brickTone = (.5, .28);

  _Style _styleOf(Town town, int i) {
    final odd = i.isOdd;
    return switch (town) {
      Town.paris => (
        roof: _Roof.mansard,
        panes: _Panes.balcony,
        foot: odd ? _Foot.door : _Foot.shop,
        front: _white,
      ),
      Town.newYork => (
        roof: _Roof.cornice,
        panes: _Panes.plain,
        foot: odd ? _Foot.shop : _Foot.steps,
        front: odd ? _soft : _brickTone,
      ),
      Town.tokyo => (
        roof: odd ? _Roof.cornice : _Roof.eaves,
        panes: odd ? _Panes.plain : _Panes.lattice,
        foot: _Foot.shop,
        front: _white,
      ),
      Town.london => (
        roof: _Roof.cornice,
        panes: _Panes.bay,
        foot: _Foot.steps,
        front: _brickTone,
      ),
      Town.cairo => (
        roof: odd ? _Roof.dome : _Roof.battlement,
        panes: _Panes.arched,
        foot: odd ? _Foot.gate : _Foot.door,
        front: odd ? _soft : _white,
      ),
      Town.rome => (
        roof: _Roof.tiles,
        panes: _Panes.shutters,
        foot: odd ? _Foot.arcade : _Foot.door,
        front: odd ? _soft : _white,
      ),
      Town.sanFrancisco => (
        roof: _Roof.peak,
        panes: _Panes.bay,
        foot: _Foot.steps,
        front: odd ? _soft : _white,
      ),
      Town.rio => (
        roof: odd ? _Roof.tiles : _Roof.wave,
        panes: _Panes.shutters,
        foot: _Foot.arcade,
        front: odd ? _soft : _white,
      ),
      Town.venice => (
        roof: odd ? _Roof.battlement : _Roof.tiles,
        panes: _Panes.arched,
        foot: _Foot.arcade,
        front: odd ? _soft : _white,
      ),
      Town.istanbul => (
        roof: odd ? _Roof.dome : _Roof.tiles,
        panes: _Panes.bay,
        foot: _Foot.door,
        front: odd ? _soft : _white,
      ),
      Town.moscow => (
        roof: _Roof.peak,
        panes: _Panes.shutters,
        foot: _Foot.door,
        front: odd ? _soft : _white,
      ),
      Town.athens => (
        roof: odd ? _Roof.cornice : _Roof.peak,
        panes: _Panes.balcony,
        foot: _Foot.door,
        front: _white,
      ),
      Town.beijing => (
        roof: _Roof.eaves,
        panes: _Panes.lattice,
        foot: _Foot.gate,
        front: odd ? _white : _soft,
      ),
      Town.amsterdam => (
        roof: odd ? _Roof.bell : _Roof.peak,
        panes: _Panes.plain,
        foot: _Foot.door,
        front: odd ? _white : _brickTone,
      ),
      Town.barcelona => (
        roof: _Roof.wave,
        panes: _Panes.balcony,
        foot: _Foot.shop,
        front: odd ? _soft : _white,
      ),
      Town.berlin => (
        roof: odd ? _Roof.mansard : _Roof.tiles,
        panes: _Panes.plain,
        foot: odd ? _Foot.door : _Foot.shop,
        front: _white,
      ),
      Town.prague => (
        roof: odd ? _Roof.peak : _Roof.bell,
        panes: _Panes.plain,
        foot: _Foot.arcade,
        front: odd ? _soft : _white,
      ),
      Town.madrid => (
        roof: _Roof.tiles,
        panes: _Panes.balcony,
        foot: _Foot.shop,
        front: odd ? _white : _soft,
      ),
      Town.lisbon => (
        roof: _Roof.tiles,
        panes: _Panes.balcony,
        foot: _Foot.door,
        front: odd ? _soft : _white,
      ),
      Town.hongKong => (
        roof: _Roof.cornice,
        panes: _Panes.lattice,
        foot: _Foot.shop,
        front: odd ? _white : _soft,
      ),
      Town.bangkok => (
        roof: _Roof.eaves,
        panes: _Panes.shutters,
        foot: _Foot.shop,
        front: _white,
      ),
      Town.kyoto => (
        roof: _Roof.eaves,
        panes: _Panes.lattice,
        foot: _Foot.shop,
        front: _soft,
      ),
      Town.jerusalem => (
        roof: odd ? _Roof.battlement : _Roof.dome,
        panes: _Panes.arched,
        foot: _Foot.gate,
        front: _white,
      ),
      Town.dubai => (
        roof: _Roof.battlement,
        panes: _Panes.arched,
        foot: _Foot.gate,
        front: _white,
      ),
      Town.lucerne => (
        roof: odd ? _Roof.peak : _Roof.tiles,
        panes: _Panes.shutters,
        foot: _Foot.arcade,
        front: odd ? _soft : _white,
      ),
      Town.agra || Town.marrakech => (
        roof: _Roof.battlement,
        panes: _Panes.arched,
        foot: _Foot.gate,
        front: _white,
      ),
      Town.mexicoCity => (
        roof: _Roof.cornice,
        panes: _Panes.balcony,
        foot: _Foot.arcade,
        front: odd ? _brickTone : _white,
      ),
      Town.sydney => (
        roof: _Roof.cornice,
        panes: _Panes.balcony,
        foot: _Foot.steps,
        front: odd ? _soft : _white,
      ),
      Town.washington => (
        roof: _Roof.mansard,
        panes: _Panes.bay,
        foot: _Foot.steps,
        front: _brickTone,
      ),
      Town.seville => (
        roof: odd ? _Roof.cornice : _Roof.tiles,
        panes: _Panes.balcony,
        foot: _Foot.gate,
        front: _white,
      ),
      Town.granada => (
        roof: _Roof.tiles,
        panes: _Panes.shutters,
        foot: odd ? _Foot.gate : _Foot.door,
        front: _white,
      ),
      Town.florence => (
        roof: _Roof.tiles,
        panes: odd ? _Panes.arched : _Panes.shutters,
        foot: _Foot.arcade,
        front: odd ? _white : _soft,
      ),
      Town.budapest => (
        roof: _Roof.mansard,
        panes: _Panes.arched,
        foot: _Foot.door,
        front: _white,
      ),
      Town.edinburgh => (
        roof: _Roof.peak,
        panes: _Panes.bay,
        foot: odd ? _Foot.shop : _Foot.steps,
        front: odd ? _soft : _brickTone,
      ),
      Town.copenhagen => (
        roof: odd ? _Roof.peak : _Roof.mansard,
        panes: _Panes.plain,
        foot: odd ? _Foot.shop : _Foot.door,
        front: const [_white, _brickTone, _soft][i % 3],
      ),
      Town.vienna => (
        roof: _Roof.mansard,
        panes: _Panes.arched,
        foot: _Foot.door,
        front: _white,
      ),
      Town.krakow => (
        roof: _Roof.peak,
        panes: _Panes.shutters,
        foot: _Foot.arcade,
        front: odd ? _soft : _white,
      ),
      Town.bergen => (
        roof: _Roof.peak,
        panes: _Panes.plain,
        foot: _Foot.steps,
        front: _white,
      ),
      Town.quebec => (
        roof: _Roof.peak,
        panes: _Panes.shutters,
        foot: _Foot.steps,
        front: odd ? _soft : _white,
      ),
      Town.havana => (
        roof: _Roof.cornice,
        panes: _Panes.balcony,
        foot: _Foot.arcade,
        front: odd ? _brickTone : _white,
      ),
      Town.cartagena => (
        roof: _Roof.tiles,
        panes: _Panes.balcony,
        foot: _Foot.gate,
        front: odd ? _soft : _white,
      ),
      Town.cusco => (
        roof: _Roof.tiles,
        panes: _Panes.balcony,
        foot: _Foot.gate,
        front: _white,
      ),
      Town.buenosAires => (
        roof: _Roof.cornice,
        panes: _Panes.shutters,
        foot: _Foot.shop,
        front: odd ? _brickTone : _white,
      ),
      Town.kathmandu => (
        roof: _Roof.eaves,
        panes: _Panes.lattice,
        foot: _Foot.shop,
        front: _soft,
      ),
      Town.samarkand => (
        roof: _Roof.battlement,
        panes: _Panes.arched,
        foot: _Foot.gate,
        front: _white,
      ),
      Town.hanoi => (
        roof: _Roof.cornice,
        panes: _Panes.balcony,
        foot: _Foot.shop,
        front: const [_white, _soft, _brickTone][i % 3],
      ),
      Town.seoul => (
        roof: _Roof.eaves,
        panes: _Panes.lattice,
        foot: _Foot.gate,
        front: _white,
      ),
      Town.zanzibar => (
        roof: _Roof.battlement,
        panes: _Panes.balcony,
        foot: _Foot.gate,
        front: odd ? _soft : _white,
      ),
      Town.capeTown => (
        roof: _Roof.bell,
        panes: _Panes.shutters,
        foot: _Foot.door,
        front: _white,
      ),
    };
  }

  void _front(Town town, int index, (double, double, double, double, int) p) {
    final (at, drop, w0, h0, _) = p;
    if (town == Town.amsterdam) return _canalFront(index, p);
    final style = _styleOf(town, index);
    final w = (w0 * k).roundToDouble(), h = (h0 * k).roundToDouble();
    final x = (at * b.span).roundToDouble();
    final base = (floor(x + w / 2) + drop * k).roundToDouble(), y = base - h;
    final fw = (w * .66).roundToDouble(),
        one = math.max(1.0, k.roundToDouble());
    final front = style.front;
    final side = switch (front.$1) {
      > .9 => (.76, .3),
      > .6 => (.5, .22),
      _ => (.25, .14),
    };
    if (style.roof == _Roof.dome) {
      dome(x + w * .5, y, w * .32, w * .3, (.96, .5), .2);
    }
    face(x, y, fw, h, front, nx: -.05);
    face(x + fw, y, w - fw, h, side, nx: .03);
    // Los bajos solo se distinguen si hay sitio para una planta encima.
    final low = h >= 11 * k ? 6 * k : 0.0;
    _openings(style.panes, x, y, w, fw, h - (low > 0 ? low : 5 * k), front);
    _groundFloor(low > 0 ? style.foot : _Foot.door, x, fw, base, front);
    _roofing(style.roof, x, y, w, fw, one, front, side);
    settle(
      x,
      w,
      base,
      green: !const {
        Town.cairo,
        Town.dubai,
        Town.venice,
        Town.jerusalem,
      }.contains(town),
    );
  }

  /// Las casas del canal: pegadas, cada una con su color, su frontón y sus tres plantas.
  void _canalFront(int i, (double, double, double, double, int) p) {
    final (at, drop, w0, h0, _) = p;
    final w = (w0 * k).roundToDouble(), h = (h0 * k).roundToDouble();
    final x = (at * b.span).roundToDouble();
    final base = (floor(x + w / 2) + drop * k).roundToDouble(), y = base - h;
    final Shade front = const [
      (.96, .54),
      (.25, .2),
      (.76, .4),
      (.5, .26),
    ][i % 4];
    final Shade trim = front.$1 > .6 ? (.25, .16) : (.96, .5);
    final one = math.max(1.0, k.roundToDouble()), mid = x + (w - one) / 2;
    face(x, y, w - one, h, front, nx: -.04);
    rect(x + w - one, y, one, h, (.05, .06));
    // Frontones: de escalones, de campana, de cuello y en punta.
    final up = (6 * k).roundToDouble();
    for (var j = 0.0; j < up; j++) {
      final t = (j + 1) / up;
      final part = switch (i % 4) {
        0 => ((t * 3).ceil() / 3) * .88,
        1 => t < .5 ? .3 + t * .5 : .55 + math.pow(t * 2 - 1, 2) * .4,
        2 => t < .72 ? .46 : .9,
        _ => t * .94,
      };
      final half = math.max(1.0, ((w - one) / 2 * part).roundToDouble());
      rect(mid - half, y - up + j, half * 2, 1, j < 1 ? trim : front);
      if (front.$1 > .6) continue;
      // En las oscuras, el perfil del frontón en claro.
      rect(mid - half, y - up + j, 1, 1, trim);
      rect(mid + half - 1, y - up + j, 1, 1, trim);
    }
    // La viga de la polea.
    rect(mid - one, y - up * .45, one * 2, math.max(1, 1.8 * k), (.05, .04));
    rect(x, y, w - one, 1, trim);
    final ww = math.max(1.0, (1.8 * k).roundToDouble());
    final wh = math.max(2.0, (3.4 * k).roundToDouble());
    final gap = ((w - one) / 3).roundToDouble();
    for (var j = y + (2 * k).round(); j + wh < base - 5 * k; j += 5.6 * k) {
      for (var q = 0; q < 2; q++) {
        final px = x + gap * (q + 1) - (ww / 2).floor() - q % 1;
        final row = j.roundToDouble();
        lampRect(px, row, ww, wh, .05, kindle(px, row));
        // En las fachadas oscuras, el cristal va enmarcado en claro.
        if (front.$1 < .6) rect(px, row, ww, 1, trim);
      }
    }
    final dh = (4 * k).roundToDouble();
    rect(x + one, base - dh, (2 * k).round(), dh, (.05, .03));
    if (front.$1 < .6) rect(x + one, base - dh - 1, (2 * k).round(), 1, trim);
    lampRect(x + w - one * 2 - ww * 2, base - dh, ww * 2, dh * .6, .05, .1);
    settle(x, w - one, base, green: i.isEven);
  }

  void _openings(
    _Panes kind,
    double x,
    double y,
    double w,
    double fw,
    double room,
    Shade front,
  ) {
    final ww = math.max(1.0, (1.8 * k).roundToDouble());
    final wh = math.max(2.0, (2.8 * k).roundToDouble());
    final gap = ((kind == _Panes.plain ? 3.6 : 4.6) * k).roundToDouble();
    final n = math.max(1, ((fw - 1.6 * k) / gap).floor());
    final from = x + ((fw - (n - 1) * gap - ww) / 2).roundToDouble();
    const dark = (.25, .14);
    for (
      var top = y + (2 * k).round();
      top + wh <= y + room + .5;
      top += (5.4 * k).round()
    ) {
      if (kind == _Panes.lattice) {
        lampRect(x + 1, top, fw - 2, wh, .05, kindle(x, top));
        for (var i = 3.0; i < fw - 2; i += 3) {
          rect(x + i, top, 1, wh, front);
        }
      } else {
        for (var i = 0; i < n; i++) {
          final at = from + i * gap;
          if (kind == _Panes.bay) {
            // El mirador, saliente: claro por delante y con su sombra debajo.
            rect(at - 1, top - 1, ww + 2, wh + 2, (
              front.$1 > .9 ? .76 : .96,
              .46,
            ));
            rect(at - 1, top + wh + 1, ww + 2, 1, dark);
          }
          if (kind == _Panes.shutters) {
            rect(at - 1, top, 1, wh, dark);
            rect(at + ww, top, 1, wh, dark);
          }
          lampRect(at, top, ww, wh, .05, kindle(at, top));
          if (kind == _Panes.arched) rect(at, top, 1, 1, front);
          if (kind == _Panes.balcony) rect(at - 1, top + wh, ww + 2, 1, dark);
        }
      }
      final cw = w - fw;
      if (cw >= 4 * k) {
        lampRect(
          x + fw + ((cw - ww) / 2).round(),
          top,
          ww,
          wh,
          .05,
          kindle(x + fw, top),
        );
      }
    }
  }

  void _groundFloor(_Foot kind, double x, double fw, double base, Shade front) {
    const hole = (.05, .03);
    final dw = math.max(1.0, (2.2 * k).roundToDouble());
    final dh = (4.4 * k).roundToDouble();
    switch (kind) {
      case _Foot.door:
        rect(x + (1.6 * k).round(), base - dh, dw, dh, hole);
      case _Foot.steps:
        final up = math.max(1, (1.4 * k).round());
        rect(x + 1, base - dh - up, dw, dh, hole);
        for (var j = 0; j < up; j++) {
          rect(x - up + j, base - up + j, dw + up + 1, 1, (.96, .5));
        }
        lampRect(
          x + fw - (3 * k).round(),
          base - dh,
          math.max(1, (1.8 * k).round()),
          (2 * k).round(),
          .05,
          kindle(x, base),
        );
      case _Foot.arcade:
        final gap = (4 * k).roundToDouble(), n = (fw / gap).floor();
        final from = x + ((fw - n * gap) / 2).round() + 1;
        for (var i = 0; i < n; i++) {
          final aw = gap - math.max(1, k.round());
          rect(from + i * gap, base - dh + 1, aw, dh - 1, hole);
          if (aw >= 3) rect(from + i * gap + 1, base - dh, aw - 2, 1, hole);
        }
      case _Foot.gate:
        final cx = x + (fw / 2).floor(), half = (1.6 * k).roundToDouble();
        rect(cx - half - 1, base - dh - 1, half * 2 + 3, dh + 1, (.5, .24));
        rect(cx - half, base - dh, half * 2 + 1, dh, hole);
        rect(cx - half, base - dh, 1, 1, (.5, .24));
        rect(cx + half, base - dh, 1, 1, (.5, .24));
      case _Foot.shop:
        // Escaparate encendido bajo un toldo a rayas.
        final top = base - (4 * k).round();
        lampRect(x + 1, top, fw - 2, 3 * k, .05, .12);
        rect(x + 1 + (fw * .55).round(), top, 1, 4 * k, front);
        rect(x + 2 + (fw * .55).round(), top, dw, 4 * k, hole);
        for (var i = -1.0; i < fw; i++) {
          final stripe = (i / math.max(1, 1.5 * k)).floor().isOdd;
          final c = stripe ? (.96, .5) : (.25, .16);
          rect(x + i, top - (2 * k).round(), 1, (2 * k).round(), c);
        }
    }
  }

  void _roofing(
    _Roof kind,
    double x,
    double y,
    double w,
    double fw,
    double one,
    Shade front,
    Shade side,
  ) {
    const tile = (.25, .1), line = (.05, .05);
    switch (kind) {
      case _Roof.mansard:
        final rh = (4.4 * k).roundToDouble();
        for (var j = 0.0; j < rh; j++) {
          final inset = ((1 - j / rh) * 1.8 * k).roundToDouble();
          rect(
            x + inset,
            y - rh + j,
            w - inset * 2,
            1,
            j < 1 ? (.5, .2) : tile,
          );
          rect(x + fw, y - rh + j, w - fw - inset, 1, j < 1 ? tile : line);
        }
        for (var i = (2 * k).round(); i < fw - 2 * k; i += (4.6 * k).round()) {
          final dw = math.max(1, (1.6 * k).round());
          rect(x + i, y - rh + 1, dw + 1, rh - 2, (.96, .5));
          lampRect(x + i, y - rh + 2, dw, rh - 3, .05, kindle(x + i, y));
        }
        rect(x - 1, y, w + 1, 1, (.76, .4));
        rect(x + w * .8, y - rh - one, one, one, (.5, .24));
      case _Roof.cornice:
        rect(x - 1, y - one, fw + 1, one, (.96, .56));
        rect(x + fw, y - one, w - fw + 1, one, (.76, .34));
        rect(x, y, fw, 1, (.25, .16));
        // Chimeneas en fila.
        for (final t in const [.2, .7]) {
          rect(x + (w * t).round(), y - one - 2 * k, 2 * one, 2 * k, side);
        }
      case _Roof.tiles:
        gable(x, y, w, (3.6 * k).roundToDouble(), tile, steep: .1, eaves: 1);
      case _Roof.eaves:
        _eaves(x + w / 2, y + 1, w * .5 + 2.4 * k, 5.4 * k, (.25, .12));
      case _Roof.bell:
        // El tejado, detrás; delante, el frontón de curvas con su óculo.
        final rh = (6 * k).roundToDouble();
        for (var j = 0.0; j < rh * .6; j++) {
          rect(x + fw * .5, y - j - 1, w - fw * .5 - j * .6, 1, tile);
        }
        for (var j = 0.0; j < rh; j++) {
          final t = 1 - j / rh;
          final half =
              fw *
              .5 *
              (t > .72
                  ? .42 * math.sqrt((1 - t) / .28)
                  : t > .38
                  ? .42
                  : .42 + .58 * math.pow(1 - t / .38, 1.6));
          final cx = x + fw / 2, reach = math.max(1.0, half);
          rect(cx - reach, y - rh + j, reach * 2, 1, front);
          rect(cx + reach - 1, y - rh + j, 1, 1, (.5, .24));
        }
        lampRect(
          x + (fw / 2 - k * .5).round(),
          y - (3.4 * k).round(),
          one,
          one,
          .05,
          .4,
        );
        rect(x - 1, y, fw + 2, 1, (.76, .4));
      case _Roof.peak:
        final half = (fw / 2).ceilToDouble();
        for (var j = 0.0; j < half; j++) {
          rect(x + half - j - 1, y - half + j, w - fw + j + 1, 1, tile);
          rect(x + half - j, y - half + j, j * 2, 1, front);
          rect(x + half - j - 1, y - half + j, 1, 1, tile);
          rect(x + half + j, y - half + j, 1, 1, line);
        }
        lampRect(
          x + half - one,
          y - half * .45,
          one,
          math.max(1, 1.6 * k),
          .05,
          kindle(x, y),
        );
        rect(x + fw, y, w - fw + 1, 1, line);
      case _Roof.dome:
        rect(x - 1, y, w + 1, 1, (.96, .56));
        rect(x, y + 1, fw, 1, (.5, .26));
      case _Roof.battlement:
        for (var i = 0.0; i < w; i += 3 * one) {
          rect(x + i, y - one, 2 * one, one, i < fw ? front : side);
        }
        rect(x, y + 1, fw, 1, (.5, .26));
      case _Roof.wave:
        for (var i = 0.0; i < w; i++) {
          final up =
              (math.sin(i / math.max(1, w - 1) * math.pi * 2.99).abs() *
                      2.4 *
                      k)
                  .roundToDouble() +
              1;
          rect(x + i, y - up, 1, up, i < fw ? front : side);
          rect(x + i, y - up, 1, 1, i < fw ? (.5, .3) : (.25, .14));
        }
    }
  }

  /// Los árboles del muelle: el de en medio, que se adorna en las fiestas, y el de la punta.
  void _planting(Town town) {
    final x = feastTree(_land).$1 * b.span, size = feastTree(_land).$2 * k;
    switch (town) {
      case Town.cairo ||
          Town.rio ||
          Town.bangkok ||
          Town.dubai ||
          Town.hongKong:
        palm(x, size);
        palm(.488 * b.span, 21 * k);
        palm(.995 * b.span, 17 * k);
      case Town.moscow || Town.berlin || Town.beijing || Town.prague:
        pine(x, size);
        pine(.488 * b.span, 12 * k);
      case Town.kyoto || Town.tokyo:
        pine(x, size);
        // Un cerezo.
        tree(.488 * b.span, 14 * k, _land.season);
      case Town.athens || Town.jerusalem || Town.istanbul || Town.lisbon:
        cypress(x, size);
        cypress(.49 * b.span, 12 * k);
        cypress(.502 * b.span, 9 * k);
      case Town.seville:
        // Naranjos.
        tree(x, size * .8, Season.summer);
        palm(.488 * b.span, 20 * k);
      case Town.granada || Town.florence:
        cypress(x, size);
        cypress(.49 * b.span, 14 * k);
      case Town.copenhagen:
        pine(x, size);
      case Town.bergen || Town.kathmandu || Town.seoul || Town.quebec:
        pine(x, size);
      case Town.samarkand:
        cypress(x, size);
      case Town.havana || Town.cartagena || Town.zanzibar:
        palm(x, size);
        palm(.488 * b.span, 19 * k);
      case Town.cusco:
        tree(x, size * .7, _land.season);
        tree(.486 * b.span, 10 * k, _land.season);
      case Town.buenosAires || Town.hanoi:
        tree(x, size * .8, _land.season);
        tree(.486 * b.span, 13 * k, _land.season);
      case Town.budapest || Town.washington || Town.vienna || Town.krakow:
        pine(x, size);
        tree(.995 * b.span, 13 * k, _land.season);
      case Town.agra:
        cypress(x, size);
        cypress(.985 * b.span, 14 * k);
      case Town.marrakech:
        palm(x, size);
        palm(.485 * b.span, 22 * k);
        palm(.985 * b.span, 20 * k);
      case Town.lucerne || Town.sydney:
        pine(x, size);
        tree(.488 * b.span, 12 * k, _land.season);
      case Town.mexicoCity:
        tree(x, size * .8, _land.season);
        tree(.488 * b.span, 13 * k, _land.season);
      case Town.edinburgh:
        pine(x, size);
        tree(.488 * b.span, 11 * k, _land.season);
      case Town.rome:
        cypress(x, size);
        cypress(.49 * b.span, 13 * k);
      case Town.madrid:
        cypress(x, size);
        tree(.478 * b.span, 11 * k, _land.season);
      case Town.barcelona || Town.sanFrancisco:
        cypress(x, size);
        palm(.488 * b.span, 17 * k);
      case Town.venice || Town.capeTown:
        cypress(x, size);
      case Town.paris || Town.london || Town.newYork || Town.amsterdam:
        pine(x, size);
        tree(.49 * b.span, 13 * k, _land.season);
        tree(.995 * b.span, 11 * k, _land.season);
    }
  }
}

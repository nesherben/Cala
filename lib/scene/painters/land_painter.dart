import 'dart:math' as math;
import 'dart:typed_data';

import '../../domain/landscape.dart';
import '../noise.dart';
import '../relief_map.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';
import 'atlantic_painter.dart';
import 'canal_painter.dart';
import 'city_painter.dart';
import 'forest_painter.dart';
import 'plateau_painter.dart';
import 'steppe_painter.dart';
import 'vineyard_painter.dart';
import 'country_painter.dart';
import 'desert_painter.dart';
import 'jungle_painter.dart';
import 'land_brush.dart';
import 'land_plan.dart';
import 'mountain_painter.dart';
import 'rice_painter.dart';
import 'savanna_painter.dart';
import 'orb_painter.dart';

/// De qué depende el aspecto de la tierra. Mientras no cambia, se reutiliza lo ya
/// iluminado.
typedef LandLook = ({Light light, double snow, double grey});

LandLook landLook(ToneBuffer b, SceneState s, Glow? glow) {
  double steps(double v, int n) => (v * n).round() / n;
  return (
    light: (
      x: glow == null ? 0 : steps(glow.x / b.span, 80) * b.span,
      y: glow == null ? 0 : steps(glow.y / b.horizon, 60) * b.horizon,
      power: steps(lightPower(glow), 16),
      night: steps(s.night, 24),
      // De 0 a 1 según se encienden las ventanas.
      lamps: steps(
        [
          smoothstep(.3, .8, s.night),
          smoothstep(.3, .8, s.storm),
          smoothstep(.4, .9, s.fog),
        ].reduce(math.max),
        12,
      ),
    ),
    snow: steps(s.snow, 12),
    // Lo tapado que está el cielo, solo de día. En la niebla no: lo borra ella.
    grey: steps(
      [s.cover, s.rain, s.snow].reduce(math.max).clamp(0.0, 1.0) *
          (1 - s.night) *
          (1 - s.fog),
      12,
    ),
  );
}

/// Las formas de la tierra, sin luz. No cambian nunca: basta una vez por tamaño.
ReliefMap landRelief(ToneBuffer b, Noise noise) {
  final map = ReliefMap(b.width, b.height, round: b.round, land: b.land);
  switch (b.land.kind) {
    case LandKind.cove:
      _Cove(map, noise)
        ..farCoast()
        ..island()
        ..headland()
        ..village()
        ..lighthouse();
    case LandKind.city:
      CityPainter(map, noise).paint();
    case LandKind.mountain:
      MountainPainter(map, noise).paint();
    case LandKind.country:
      CountryPainter(map, noise).paint();
    case LandKind.desert:
      DesertPainter(map, noise).paint();
    case LandKind.jungle:
      JunglePainter(map, noise).paint();
    case LandKind.north:
      NorthPainter(map, noise).paint();
    case LandKind.tropic:
      TropicPainter(map, noise).paint();
    case LandKind.savanna:
      SavannaPainter(map, noise).paint();
    case LandKind.rice:
      RicePainter(map, noise).paint();
    case LandKind.ice:
      IcePainter(map, noise).paint();
    case LandKind.vineyard:
      VineyardPainter(map, noise).paint();
    case LandKind.forest:
      ForestPainter(map, noise).paint();
    case LandKind.atlantic:
      AtlanticPainter(map, noise).paint();
    case LandKind.steppe:
      SteppePainter(map, noise).paint();
    case LandKind.plateau:
      PlateauPainter(map, noise).paint();
    case LandKind.canals:
      CanalPainter(map, noise).paint();
  }
  return map;
}

/// Ilumina [map] en [b]. Donde no hay tierra queda negativo. Las plantas, que se mueven,
/// van a [plants]; si no se pide, se quedan quietas en [b].
void paintLand(
  ToneBuffer b,
  ReliefMap map,
  LandLook look,
  Noise noise, {
  ToneBuffer? plants,
}) {
  map.shade(look.light, b.tones);
  if (b.land.kind == LandKind.cove) _darkenIsland(b, look.grey);
  final green = map.green;
  if (green == null) return _paintSnow(b, map, look, noise);
  // La nieve se posa sobre el conjunto, y también debajo de cada planta.
  final all = plants ?? b, leaves = Float32List(b.tones.length);
  green.shade(look.light, leaves);
  if (plants != null) plants.tones.setAll(0, b.tones);
  for (var p = 0, end = b.horizon * b.width; p < end; p++) {
    if (leaves[p] >= 0) all.tones[p] = leaves[p];
  }
  _paintSnow(all, map, look, noise);
  if (plants != null) _paintSnow(b, map, look, noise);
}

/// Con el cielo gris, el islote se oscurece: a su mismo tono se confundía con las nubes.
void _darkenIsland(ToneBuffer b, double grey) {
  if (grey <= 0) return;
  final k = b.unit, hy = b.horizon;
  for (var y = 0; y < hy; y++) {
    final dim = 1 - .2 * grey * smoothstep(5 * k, 18 * k, (hy - y).toDouble());
    for (var x = 0; x < b.span * .46; x++) {
      final p = y * b.width + x;
      if (b.tones[p] > 0) b.tones[p] *= dim;
    }
  }
}

double lighthouseX(ToneBuffer b) => b.span * .885;

/// Alto de la torre: en los formatos bajos se acorta para que quepa entera.
double _tower(ToneBuffer b, Noise noise) {
  final room = b.horizon - cliffHeight(b, noise, lighthouseX(b));
  return math.min(48 * b.unit, room - 17 * b.unit);
}

/// Fila de la linterna del faro.
double lampY(ToneBuffer b, Noise noise) =>
    b.horizon -
    cliffHeight(b, noise, lighthouseX(b)) -
    _tower(b, noise) -
    3 * b.unit;

class _Cove extends LandBrush {
  _Cove(super.b, super.noise);

  /// Costa lejana, casi del color del cielo.
  void farCoast() {
    for (var x = 0; x < b.width; x++) {
      final h =
          (4 + noise.soft(x * .7 / k, 12) * 13) *
          k *
          (1 - smoothstep(.5, .9, x / b.width) * .5);
      for (var y = (hy - h).floor(); y < hy; y++) {
        final grain = (noise.soft(x * 3 / k, y * 4 / k) - .5) * .16;
        put(x, y, (.5 + grain, .27 + grain));
      }
    }
  }

  /// El islote de roca, con una cumbre partida.
  void island() {
    final cx = b.span * .3, half = 52 * k, height = 58 * k;
    for (var x = (cx - half).floor(); x < cx + half; x++) {
      final h = _ridge((x - cx) / half) * height;
      if (h <= 0) continue;
      final next = _ridge((x + 2 * k - cx) / half) * height;
      final top = hy - h;
      // Hacia dónde mira la ladera en conjunto.
      final slope = ((h - next) / (2 * k)).clamp(-1.6, 1.6);
      final bulge = (x - cx) / half;
      for (var y = top.floor(); y < hy; y++) {
        final down = (y - top) / height;
        // Canales que bajan abriéndose desde la cumbre.
        final spread = (x - cx) / (1 + down * 1.5);
        final a = noise.soft(spread * 4 / k + 90, y * .8 / k);
        final c = noise.soft((spread + 1.4 * k) * 4 / k + 90, y * .8 / k);
        final (fx, fy) = facets(spread, y.toDouble());
        final haze = smoothstep(.5, 1.1, down) * .1;
        final cave = (a - .5) * .4;
        put(
          x,
          y,
          (.44 + cave + haze, .24 + cave * .6 + haze),
          nx: slope * .15 + bulge * .24 + (a - c) * 2.4 + fx,
          ny: .1 + fy * .45 - down * .12,
        );
      }
    }
  }

  double _ridge(double t) {
    if (t.abs() >= 1) return 0;
    final main = math.pow(math.max(0, 1 - (t + .12).abs()), 1.7) * 1.02;
    final second = .62 * math.pow(math.max(0, 1 - (t - .36).abs() * 2), 1.2);
    final rough = (noise.soft(t * 60 + 40, 33) - .5) * .2 * (1 - t.abs());
    return math.max(0, math.max(main.toDouble(), second) + rough);
  }

  /// El acantilado: matorral arriba y la pared de roca debajo, en bloques.
  void headland() {
    for (var x = (b.span * .46).floor(); x < b.width; x++) {
      final h = cliffHeight(b, noise, x.toDouble());
      if (h < 1) continue;
      final top = hy - h;
      final green =
          (3 + noise.soft(x * 5 / k, 150) * 7) *
          k *
          const [.45, 1.0, 3.6][b.land.green + 1];
      for (var y = top.floor(); y < hy; y++) {
        final depth = y - top;
        // En la costa seca el matorral va a matas, y entre ellas asoma la roca.
        final bare =
            b.land.green < 0 &&
            noise.soft(x * 1.6 / k, 310) + depth / green * .25 > .56;
        if (depth < green && !bare) {
          final leaf = noise.soft(x * 9 / k, y * 9 / k);
          final beside = noise.soft((x + k) * 9 / k, y * 9 / k);
          put(
            x,
            y,
            leaf > .56 ? (.42, .25) : (.2, .1),
            nx: (leaf - beside) * .9,
            ny: .05,
          );
          continue;
        }
        // Más oscura hacia el agua.
        crag(x, y, top, low: smoothstep(.4, 1, depth / (h + 1)) * .08);
      }
    }
    if (b.land.green < 0) {
      palm(b.span * .835, 24 * k);
      palm(b.span * .985, 30 * k);
      return;
    }
    if (b.land.green > 0) {
      for (final (at, size) in const [(.81, 18.0), (.955, 24.0), (1.0, 27.0)]) {
        tree(at * b.span, size * k, Season.summer);
      }
      return;
    }
    // Pinos entre las rocas de la derecha.
    for (final (at, size) in const [
      (.79, 17.0),
      (.825, 13.0),
      (.945, 19.0),
      (.975, 23.0),
      (1.0, 16.0),
    ]) {
      pine(at * b.span, size * k);
    }
  }

  /// Una o dos casas, o la ermita, en cada bancal.
  void village() {
    if (b.land.green < 0) {
      palm(b.span * .5, 19 * k);
      palm(b.span * .63, 24 * k);
      palm(b.span * .738, 22 * k);
    } else if (b.land.green > 0) {
      for (final (at, size) in const [
        (.512, 15.0),
        (.62, 21.0),
        (.738, 21.0),
        (.85, 18.0),
      ]) {
        tree(at * b.span, size * k, Season.summer);
      }
    } else {
      cypress(b.span * .5, 13 * k);
      cypress(b.span * .624, 17 * k);
      cypress(b.span * .744, 17 * k);
      cypress(b.span * .85, 14 * k);
    }
    // En los formatos pequeños, una casa por bancal: más se amontonan.
    town();
    if (b.land.size > 0) chapel(b.span * .762, 0);
  }

  void lighthouse() {
    final fx = lighthouseX(b), base = floor(fx) + 3 * k;
    final tower = _tower(b, noise), top = base - tower;
    // Casa del farero: esta enseña el costado derecho.
    final hx = fx + 5 * k, roof = base - 11 * k;
    rect(hx, roof, 17 * k, 11 * k, wall, nx: -.1, ny: .03);
    rect(fx + 16 * k, roof, 6 * k, 11 * k, (.78, .5), nx: .24, ny: .03);
    rect(hx, roof, 17 * k, 1.6 * k, (.34, .16), ny: .1);
    window(fx + 10 * k, base - 7 * k);
    // Torre redonda que se estrecha, a franjas.
    for (var y = top; y < base; y++) {
      final t = (y - top) / tower, half = (4.3 + t * 3) * k;
      final band = (t * 6).floor().isOdd;
      for (var x = -half; x <= half; x++) {
        final turn = x / half;
        put(
          fx + x,
          y,
          band ? (.25, .27) : (.84, .57),
          nx: turn * (band ? .13 : .3),
          ny: .02,
        );
      }
    }
    rect(fx - 1.6 * k, base - 7 * k, 3.4 * k, 7 * k, (.12, .05));
    lampRect(fx - k, top + tower * .42, 2.2 * k, 3.6 * k, .12, .3);
    lampRect(fx - k, top + tower * .1, 2.2 * k, 3 * k, .12, .3);
    // Balcón, linterna y cúpula.
    const iron = (.06, .06), rail = (.12, .2);
    rect(fx - 6.5 * k, top - 1.5 * k, 13 * k, 2.2 * k, iron);
    rect(fx - 6.5 * k, top - 4.5 * k, 13 * k, 1, rail);
    for (var i = -6; i <= 6; i += 3) {
      rect(fx + i * k, top - 4.5 * k, 1, 3 * k, rail);
    }
    lampRect(fx - 3.6 * k, top - 9.5 * k, 7.2 * k, 8 * k, .66, .3);
    lampRect(fx, top - 8 * k, 1, 6 * k, .3, .3);
    rect(fx - 3.6 * k, top - 9.5 * k, 1, 8 * k, iron);
    rect(fx + 3 * k, top - 9.5 * k, 1, 8 * k, iron);
    dome(fx, top - 9.5 * k, 5 * k, 4 * k, (.13, .13), .14);
    rect(fx - 5 * k, top - 9.5 * k, 10 * k, 1.4 * k, iron);
    rect(fx, top - 17 * k, 1, 4 * k, iron);
  }
}

/// Donde los prados y los cultivos se blanquean al nevar.
/// La estepa no está: en invierno ya es clara, y dos veces quedaba en una mancha blanca.
const _fields = {
  LandKind.mountain,
  LandKind.country,
  LandKind.rice,
  LandKind.north,
  LandKind.vineyard,
  LandKind.forest,
  LandKind.atlantic,
  LandKind.plateau,
  LandKind.canals,
};

/// Nieve posada donde la tierra acaba contra el cielo.
void _paintSnow(ToneBuffer b, ReliefMap map, LandLook look, Noise noise) {
  final amount = look.snow;
  if (amount <= 0) return;
  // De noche no hay luz que la encienda: del todo blanca, perfilaba la tierra con una raya.
  final white = 1 - .28 * look.light.night;
  final w = b.width, kind = b.land.kind;
  for (var x = 0; x < w; x++) {
    // A lo lejos la capa es fina, y al nivel del mar no llega a cuajar.
    final deep = (x < b.span * .47 ? 1.4 : 3.4) * b.unit * amount;
    var open = deep;
    // En la cala, la costa del fondo es una franja llana: blanca parecía una raya en el mar.
    final low = (kind == LandKind.cove && x < b.span * .47 ? 18 : 7) * b.unit;
    for (var y = 0; y < b.horizon; y++) {
      final p = y * w + x;
      if (b.tones[p] < 0) {
        open = deep;
      } else if (open > 0 && b.horizon - y > low) {
        b.tones[p] = white;
        open--;
      } else if (kind == LandKind.cove) {
        // En la roca se agarra a rodales; en casas y bosques parecerían manchas.
        final rock = map.tones[p] > .26 && map.tones[p] < .74;
        if (rock && noise.at(x * 5, y * 7) > 1.05 - amount * .4) {
          b.tones[p] = math.max(b.tones[p], .9 * white);
        }
      } else if (_fields.contains(kind) && b.tones[p] > .28) {
        // Prados y cultivos se blanquean por igual; árboles y tejados resaltan.
        b.tones[p] = math.min(.95, b.tones[p] * (1 + .45 * amount));
      }
    }
  }
}

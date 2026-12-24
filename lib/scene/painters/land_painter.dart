import 'dart:math' as math;

import '../noise.dart';
import '../relief_map.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';
import 'orb_painter.dart';

/// De qué depende el aspecto de la tierra. Mientras no cambia, se reutiliza lo ya
/// iluminado.
typedef LandLook = ({Light light, double snow});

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
  );
}

/// Las formas de la tierra, sin luz. No cambian nunca: basta una vez por tamaño.
ReliefMap landRelief(ToneBuffer b, Noise noise) {
  final map = ReliefMap(b.width, b.height, round: b.round);
  _Land(map, noise)
    ..farCoast()
    ..island()
    ..headland()
    ..village()
    ..lighthouse();
  return map;
}

/// Ilumina [map] en [b]. Donde no hay tierra queda negativo.
void paintLand(ToneBuffer b, ReliefMap map, LandLook look, Noise noise) {
  map.shade(look.light, b.tones);
  _paintSnow(b, look.snow, noise);
}

/// Altura del acantilado sobre el horizonte en cada columna, en píxeles.
double cliffHeight(ToneBuffer b, Noise noise, double x) {
  final t = x / b.span;
  final rise =
      smoothstep(.47, .58, t) * .09 +
      smoothstep(.56, .74, t) * .1 +
      smoothstep(.72, .84, t) * .07;
  final rough = noise.soft(x * 1.6 / b.unit, 70) - .5;
  return b.height * rise + rough * 7 * b.unit * smoothstep(.47, .56, t);
}

/// Fila del suelo en la columna [x].
double ground(ToneBuffer b, Noise noise, double x) =>
    b.horizon - cliffHeight(b, noise, x);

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

/// Tono de día y de noche.
typedef _Tone = (double, double);

class _Land {
  _Land(this.b, this.noise) : k = b.unit, hy = b.horizon;

  final ReliefMap b;
  final Noise noise;
  final double k;
  final int hy;

  /// Prepara el pincel y devuelve el tono de día.
  double _use(_Tone c, double nx, double ny) {
    b.surface = (dark: c.$2, nx: nx, ny: ny, lamp: 0, lit: 0);
    return c.$1;
  }

  void _put(num x, num y, _Tone c, {double nx = 0, double ny = 0}) =>
      b.put(x, y, _use(c, nx, ny));

  void _rect(
    num x,
    num y,
    num w,
    num h,
    _Tone c, {
    double nx = 0,
    double ny = 0,
  }) => b.rect(x, y, w, h, _use(c, nx, ny));

  void _disc(num x, num y, num rx, num ry, _Tone c) =>
      b.disc(x, y, rx, ry, _use(c, 0, 0));

  /// Costa lejana, casi del color del cielo.
  void farCoast() {
    for (var x = 0; x < b.width; x++) {
      final h =
          (4 + noise.soft(x * .7 / k, 12) * 13) *
          k *
          (1 - smoothstep(.5, .9, x / b.width) * .5);
      for (var y = (hy - h).floor(); y < hy; y++) {
        final grain = (noise.soft(x * 3 / k, y * 4 / k) - .5) * .16;
        _put(x, y, (.5 + grain, .27 + grain));
      }
    }
  }

  /// Relieve fino de la roca en un punto: facetas de unos pocos píxeles.
  (double, double) _facets(double x, double y) {
    double at(double x, double y) => noise.soft(x * 8 / k + 300, y * 5 / k);
    final here = at(x, y);
    return (here - at(x + 1.3 * k, y), at(x, y + 1.3 * k) - here);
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
        final (fx, fy) = _facets(spread, y.toDouble());
        final haze = smoothstep(.5, 1.1, down) * .1;
        final cave = (a - .5) * .4;
        _put(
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

  /// El acantilado: matorral arriba, estratos y grietas, rocas en la orilla.
  void headland() {
    for (var x = (b.span * .46).floor(); x < b.width; x++) {
      final h = cliffHeight(b, noise, x.toDouble());
      if (h < 1) continue;
      final top = hy - h;
      final green = (3 + noise.soft(x * 5 / k, 150) * 7) * k;
      for (var y = top.floor(); y < hy; y++) {
        final depth = y - top;
        if (depth < green) {
          final leaf = noise.soft(x * 9 / k, y * 9 / k);
          final beside = noise.soft((x + k) * 9 / k, y * 9 / k);
          _put(
            x,
            y,
            leaf > .56 ? (.42, .25) : (.2, .1),
            nx: (leaf - beside) * .9,
            ny: .05,
          );
          continue;
        }
        // Grietas verticales torcidas y capas casi horizontales.
        final bend = noise.soft(x * .8 / k, y * 1.2 / k) * 9;
        double crack(double x) =>
            noise.soft(x * 5 / k + bend, y * 1.1 / k + 40);
        double strata(double y) => noise.soft(x * .5 / k, y * 6 / k + 200);
        final a = crack(x.toDouble()), c = crack(x + 1.2 * k);
        final layer = strata(y.toDouble());
        final (fx, fy) = _facets(x + bend, y.toDouble());
        final cave = (a - .5) * .5 + (layer - .5) * .3 - (layer < .3 ? .14 : 0);
        _put(
          x,
          y,
          ((.42 + cave).clamp(.06, .8), (.27 + cave * .7).clamp(.04, .5)),
          nx: (a - c) * 3 + fx * .6,
          // Las repisas de los estratos reciben la luz de arriba.
          ny: .03 + (strata(y + 1.2 * k) - layer) * .5 + fy * .4,
        );
      }
    }
    // Pinos entre las rocas de la derecha.
    for (final (at, size) in const [
      (.79, 17.0),
      (.825, 13.0),
      (.945, 19.0),
      (.975, 23.0),
      (1.0, 16.0),
    ]) {
      _pine(at * b.span, size * k);
    }
  }

  double ground(double x) => hy - cliffHeight(b, noise, x);

  /// Pino, por capas.
  void _pine(double x, double size) {
    final base = ground(x) + 2 * k;
    b.line(
      x,
      base - size * .3,
      x,
      base,
      _use((.05, .05), 0, 0),
      thick: math.max(1, 1.4 * k),
    );
    for (var y = 0.0; y < size; y++) {
      final t = y / size;
      final layer = (t * 4.5) % 1;
      final half = (.8 + t * size * .24) * (.55 + layer * .6);
      for (var i = -half; i <= half; i++) {
        final n = noise.at((x + i * 7).round(), (y * 11).round());
        _put(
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

  void _cypress(double x, double size) {
    final base = ground(x) + 2 * k;
    for (var y = 0.0; y < size; y++) {
      final t = y / size;
      final half = math.sin(math.pow(t, .7) * math.pi * .86) * size * .15 + .3;
      for (var i = -half; i <= half; i++) {
        _put(
          x + i,
          base - size + y,
          (.17, .08),
          nx: i / half * .17,
          ny: .05 - t * .1,
        );
      }
    }
  }

  void village() {
    final narrow = b.span < 200 * k;
    // En bancales: las de detrás primero.
    const back = [
      (.6, -9.0, 14.0, 12.0, 0),
      (.665, -10.0, 13.0, 14.0, 1),
      (.725, -8.0, 14.0, 12.0, 0),
    ];
    const front = [
      (.515, 3.0, 14.0, 11.0, 1),
      (.565, 5.0, 16.0, 13.0, 0),
      (.625, 7.0, 15.0, 13.0, 1),
      (.685, 8.0, 17.0, 14.0, 0),
      (.745, 6.0, 15.0, 13.0, 1),
    ];
    _cypress(b.span * .598, 19 * k);
    _cypress(b.span * .705, 23 * k);
    for (final h in back) {
      if (!narrow) _house(h);
    }
    _chapel(b.span * (narrow ? .7 : .652), narrow ? 0 : -14);
    _cypress(b.span * .575, 15 * k);
    _cypress(b.span * .765, 21 * k);
    for (var i = 0; i < front.length; i++) {
      if (!narrow || i.isEven) _house(front[i]);
    }
    if (!narrow) _cypress(b.span * .548, 12 * k);
  }

  static const _wall = (.86, .54);

  /// Cada ventana se enciende en su momento.
  double _when(double x, double y) =>
      ((noise.at((x / k * 31).round(), (y / k * 17).round()) - .2) / .6).clamp(
        .05,
        .95,
      );

  /// Algo que se enciende: [off] apagado y [on] encendido.
  void _lampRect(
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

  void _window(double x, double y) {
    final w = 3 * k, h = 4 * k, when = _when(x, y);
    // Alféizar.
    if (w >= 2.6) _rect(x - .5, y + h, w + 1, 1, (.6, .5));
    _lampRect(x, y, w, h, .12, when);
    if (w >= 2.6) _lampRect(x + w / 2, y, 1, h, .3, when, on: .5);
  }

  /// La fachada mira al frente y algo a la derecha; el costado, a la izquierda.
  void _house((double, double, double, double, int) house) {
    final (at, drop, w0, h0, kind) = house;
    final x = at * b.span, w = w0 * k, h = h0 * k;
    final base = ground(x + w / 2) + drop * k;
    final y = base - h, sideW = w * .3;
    _rect(x, y, w, h, _wall, nx: .17, ny: .03);
    _rect(x, y, sideW, h, (.78, .5), nx: -.24, ny: .03);
    _rect(x - .5, base, w + 1, 1.5 * k, (.26, .1));
    if (kind == 0) {
      // Azotea con pretil y chimenea.
      _rect(x - k * .6, y - 1.2 * k, w + 1.2 * k, 1.6 * k, _wall, ny: .14);
      _rect(x, y + .8 * k, w, 1, (.56, .2));
      _rect(x + w * .66, y - 5 * k, 2.4 * k, 4 * k, (.74, .46), nx: .16);
    } else {
      // Tejado a dos aguas, con hileras de tejas.
      final rh = 5.5 * k;
      for (var j = 0.0; j < rh; j++) {
        final inset = (1 - j / rh) * w * .3;
        for (var i = -1.5 * k + inset; i < w + 1.5 * k - inset; i++) {
          final tile = (i.round() + j.round()).isEven;
          _put(
            x + i,
            y - rh + j,
            tile ? (.44, .21) : (.29, .13),
            nx: i < sideW ? -.2 : .13,
            ny: .1,
          );
        }
      }
      _rect(x - 1.5 * k, y, w + 3 * k, 1, (.16, .06));
    }
    final a = x + sideW + 1.4 * k;
    _window(a, y + 3 * k);
    _window(a + 5 * k, y + 3 * k);
    _rect(a + 1.4 * k, base - 5 * k, 2.8 * k, 5 * k, (.22, .1));
    if (k > .7) _put(a + 3.4 * k, base - 2.4 * k, (.8, .8));
  }

  /// Ermita con cúpula y espadaña.
  void _chapel(double x, double drop) {
    final base = ground(x) + (drop + 4) * k, w = 13 * k, h = 14 * k;
    final cx = x + w / 2;
    _dome(cx, base - h, w * .42, 6.5 * k, (.4, .2), .3);
    _rect(cx - .5, base - h - 10 * k, 1, 4 * k, (.12, .4));
    _rect(cx - 1.5 * k, base - h - 8.6 * k, 3 * k, 1, (.12, .4));
    _rect(x, base - h, w, h, _wall, nx: .17, ny: .03);
    _rect(x, base - h, w * .3, h, (.78, .5), nx: -.24, ny: .03);
    _rect(x - k, base - h, w + 2 * k, 1.4 * k, _wall, ny: .14);
    _disc(cx, base - 4 * k, 2.2 * k, 3 * k, (.14, .06));
    _rect(cx - 2.2 * k, base - 4 * k, 4.4 * k, 4 * k, (.14, .06));
    b.surface = (dark: .2, nx: 0, ny: 0, lamp: _when(x, base), lit: 1);
    b.disc(cx, base - h * .66, 1.7 * k, 1.7 * k, .2);
  }

  /// Media esfera.
  void _dome(double cx, double cy, double rx, double ry, _Tone c, double bump) {
    for (var y = (cy - ry).floor(); y <= cy + ry; y++) {
      for (var x = (cx - rx).floor(); x <= cx + rx; x++) {
        final dx = (x + .5 - cx) / rx, dy = (y + .5 - cy) / ry;
        if (dx * dx + dy * dy > 1) continue;
        _put(x, y, c, nx: dx * bump, ny: -dy * bump * .8);
      }
    }
  }

  void lighthouse() {
    final fx = lighthouseX(b), base = ground(fx) + 3 * k;
    final tower = _tower(b, noise), top = base - tower;
    // Casa del farero: esta enseña el costado derecho.
    final hx = fx + 5 * k, roof = base - 11 * k;
    _rect(hx, roof, 17 * k, 11 * k, _wall, nx: -.1, ny: .03);
    _rect(fx + 16 * k, roof, 6 * k, 11 * k, (.78, .5), nx: .24, ny: .03);
    _rect(hx, roof, 17 * k, 1.6 * k, (.34, .16), ny: .1);
    _window(fx + 10 * k, base - 7 * k);
    // Torre redonda que se estrecha, a franjas.
    for (var y = top; y < base; y++) {
      final t = (y - top) / tower, half = (4.3 + t * 3) * k;
      final band = (t * 6).floor().isOdd;
      for (var x = -half; x <= half; x++) {
        final turn = x / half;
        _put(
          fx + x,
          y,
          band ? (.25, .15) : (.84, .57),
          nx: turn * (band ? .13 : .3),
          ny: .02,
        );
      }
    }
    _rect(fx - 1.6 * k, base - 7 * k, 3.4 * k, 7 * k, (.12, .05));
    _lampRect(fx - k, top + tower * .42, 2.2 * k, 3.6 * k, .12, .3);
    _lampRect(fx - k, top + tower * .1, 2.2 * k, 3 * k, .12, .3);
    // Balcón, linterna y cúpula.
    const iron = (.06, .06), rail = (.12, .2);
    _rect(fx - 6.5 * k, top - 1.5 * k, 13 * k, 2.2 * k, iron);
    _rect(fx - 6.5 * k, top - 4.5 * k, 13 * k, 1, rail);
    for (var i = -6; i <= 6; i += 3) {
      _rect(fx + i * k, top - 4.5 * k, 1, 3 * k, rail);
    }
    _lampRect(fx - 3.6 * k, top - 9.5 * k, 7.2 * k, 8 * k, .66, .3);
    _lampRect(fx, top - 8 * k, 1, 6 * k, .3, .3);
    _rect(fx - 3.6 * k, top - 9.5 * k, 1, 8 * k, iron);
    _rect(fx + 3 * k, top - 9.5 * k, 1, 8 * k, iron);
    _dome(fx, top - 9.5 * k, 5 * k, 4 * k, (.13, .07), .14);
    _rect(fx - 5 * k, top - 9.5 * k, 10 * k, 1.4 * k, iron);
    _rect(fx, top - 17 * k, 1, 4 * k, iron);
  }
}

/// Nieve posada donde la tierra acaba contra el cielo.
void _paintSnow(ToneBuffer b, double amount, Noise noise) {
  if (amount <= 0) return;
  final deep = (3.4 * b.unit * amount).ceil(), w = b.width;
  for (var x = 0; x < w; x++) {
    var open = deep;
    for (var y = 0; y < b.horizon; y++) {
      final p = y * w + x;
      if (b.tones[p] < 0) {
        open = deep;
      } else if (open > 0) {
        b.tones[p] = 1;
        open--;
      } else if (noise.at(x * 5, y * 7) > 1.05 - amount * .4) {
        b.tones[p] = math.max(b.tones[p], .9);
      }
    }
  }
}

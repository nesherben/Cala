import 'dart:math' as math;

import '../noise.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';
import 'orb_painter.dart';

/// De qué depende el aspecto de la tierra. Mientras no cambia, se reutiliza lo
/// ya dibujado.
///
/// [side] es de dónde viene la luz: −1 por la izquierda, 1 por la derecha y 0
/// desde arriba o sin luz directa. [lamps] va de 0 a 1 según se encienden.
typedef LandLook = ({double night, double side, double snow, double lamps});

LandLook landLook(ToneBuffer b, SceneState s, Glow? light) {
  double steps(double v, int n) => (v * n).round() / n;
  return (
    night: steps(s.night, 24),
    side: light == null
        ? 0
        : steps((light.x / b.width * 2 - 1) * smoothstep(0, .8, light.up), 10),
    snow: steps(s.snow, 12),
    lamps: steps(
      [
        smoothstep(.3, .8, s.night),
        smoothstep(.3, .8, s.storm),
        smoothstep(.4, .9, s.fog),
      ].reduce(math.max),
      12,
    ),
  );
}

/// Dibuja en [b] toda la tierra que asoma del mar. Donde no hay nada queda
/// negativo.
void paintLand(ToneBuffer b, LandLook look, Noise noise) {
  b.tones.fillRange(0, b.tones.length, -1);
  _Land(b, look, noise)
    ..farCoast()
    ..island()
    ..headland()
    ..village()
    ..lighthouse()
    ..snow();
}

/// Altura del acantilado sobre el horizonte en cada columna, en píxeles.
double cliffHeight(ToneBuffer b, Noise noise, double x) {
  final t = x / b.width;
  final rise =
      smoothstep(.47, .58, t) * .09 +
      smoothstep(.56, .74, t) * .1 +
      smoothstep(.72, .84, t) * .07;
  final rough = noise.soft(x * 1.6 / b.unit, 70) - .5;
  return b.height * rise + rough * 7 * b.unit * smoothstep(.47, .56, t);
}

double lighthouseX(ToneBuffer b) => b.width * .885;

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

class _Land {
  _Land(this.b, this.look, this.noise)
    : k = b.unit,
      hy = b.horizon,
      night = look.night;

  final ToneBuffer b;
  final LandLook look;
  final Noise noise;
  final double k, night;
  final int hy;

  /// Relieve sin luz de lado: el de la propia piedra.
  double get flat => 1 - look.side.abs();

  double tone(double day, double dark) => lerp(day, dark, night);

  /// Costa lejana, casi del color del cielo.
  void farCoast() {
    for (var x = 0; x < b.width; x++) {
      final h =
          (4 + noise.soft(x * .7 / k, 12) * 13) *
          k *
          (1 - smoothstep(.5, .9, x / b.width) * .5);
      for (var y = (hy - h).floor(); y < hy; y++) {
        final grain = noise.soft(x * 3 / k, y * 4 / k) - .5;
        b.put(x, y, tone(.5, .27) + grain * .16);
      }
    }
  }

  /// El islote de roca: una cumbre partida con una cara al sol y otra en sombra.
  void island() {
    final cx = b.width * .3, half = 52 * k, height = 58 * k;
    for (var x = (cx - half).floor(); x < cx + half; x++) {
      final h = _ridge((x - cx) / half) * height;
      if (h <= 0) continue;
      final next = _ridge((x + 2 * k - cx) / half) * height;
      final top = hy - h;
      // Hacia dónde mira la ladera en conjunto.
      final facing = ((h - next) / (2 * k)).clamp(-1.6, 1.6);
      for (var y = top.floor(); y < hy; y++) {
        final down = (y - top) / height;
        // Canales que bajan abriéndose desde la cumbre.
        final spread = (x - cx) / (1 + down * 1.5);
        final a = noise.soft(spread * 4 / k + 90, y * .8 / k);
        final c = noise.soft((spread + 1.4 * k) * 4 / k + 90, y * .8 / k);
        final light =
            (facing * .16 + (a - c) * 2.6) * look.side + (a - .5) * .7 * flat;
        final haze = smoothstep(.5, 1.1, down) * .1;
        b.put(
          x,
          y,
          (tone(.46, .24) + light * tone(1, .6) + haze).clamp(.08, .84),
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
    for (var x = (b.width * .46).floor(); x < b.width; x++) {
      final h = cliffHeight(b, noise, x.toDouble());
      if (h < 1) continue;
      final top = hy - h;
      final green = (3 + noise.soft(x * 5 / k, 150) * 7) * k;
      for (var y = top.floor(); y < hy; y++) {
        final depth = y - top;
        if (depth < green) {
          final leaf = noise.soft(x * 9 / k, y * 9 / k);
          b.put(x, y, leaf > .56 ? tone(.44, .26) : tone(.2, .1));
          continue;
        }
        // Grietas verticales torcidas y capas casi horizontales.
        final bend = noise.soft(x * .8 / k, y * 1.2 / k) * 9;
        final a = noise.soft(x * 5 / k + bend, y * 1.1 / k + 40);
        final c = noise.soft((x + 1.2 * k) * 5 / k + bend, y * 1.1 / k + 40);
        final layer = noise.soft(x * .5 / k, y * 6 / k + 200);
        final light = (a - c) * 3.4 * look.side + (a - .5) * .9 * flat;
        var v =
            tone(.42, .27) +
            light * tone(1, .6) +
            (layer - .5) * tone(.34, .24);
        if (layer < .3) v -= tone(.16, .1);
        b.put(x, y, v.clamp(.06, tone(.82, .5)));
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
      _pine(at * b.width, size * k);
    }
  }

  double ground(double x) => hy - cliffHeight(b, noise, x);

  /// Pino o ciprés, por capas y con el lado del sol más claro.
  void _pine(double x, double size) {
    final base = ground(x) + 2 * k;
    b.line(x, base - size * .3, x, base, .05, thick: math.max(1, 1.4 * k));
    for (var y = 0.0; y < size; y++) {
      final t = y / size;
      final layer = (t * 4.5) % 1;
      final half = (.8 + t * size * .24) * (.55 + layer * .6);
      for (var i = -half; i <= half; i++) {
        final sun = i * look.side > half * .25 && layer > .35;
        final n = noise.at((x + i * 7).round(), (y * 11).round());
        b.put(
          x + i,
          base - size * 1.05 + y,
          sun && n > .42 ? tone(.36, .17) : tone(.09, .03),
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
        b.put(
          x + i,
          base - size + y,
          i * look.side > half * .3 ? tone(.3, .14) : tone(.07, .03),
        );
      }
    }
  }

  void village() {
    final narrow = b.width < 200 * k;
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
    _cypress(b.width * .598, 19 * k);
    _cypress(b.width * .705, 23 * k);
    for (final h in back) {
      if (!narrow) _house(h);
    }
    _chapel(b.width * (narrow ? .7 : .652), narrow ? 0 : -14);
    _cypress(b.width * .575, 15 * k);
    _cypress(b.width * .765, 21 * k);
    for (var i = 0; i < front.length; i++) {
      if (!narrow || i.isEven) _house(front[i]);
    }
    if (!narrow) _cypress(b.width * .548, 12 * k);
  }

  double get _wall => tone(.99, .66);
  double get _shade => tone(.7, .42);

  /// Cada ventana se enciende en su momento.
  bool _lit(double x, double y) =>
      look.lamps >
      ((noise.at((x / k * 31).round(), (y / k * 17).round()) - .2) / .6).clamp(
        .05,
        .95,
      );

  void _window(double x, double y, {double size = 3}) {
    final w = size * k, h = (size + 1) * k;
    if (_lit(x, y)) {
      b.rect(x, y, w, h, 1);
      if (w >= 2.6) {
        b.line(x + w / 2, y, x + w / 2, y + h - 1, .5);
      }
    } else {
      b.rect(x, y, w, h, .12);
      if (w >= 2.6) {
        b.put(x + w / 2, y + 1, .5);
        // Alféizar.
        b.rect(x - .5, y + h, w + 1, 1, .6);
      }
    }
  }

  void _house((double, double, double, double, int) house) {
    final (at, drop, w0, h0, kind) = house;
    final x = at * b.width, w = w0 * k, h = h0 * k;
    final base = ground(x + w / 2) + drop * k;
    final y = base - h, sideW = w * .3;
    final left = look.side < 0;
    // Fachada y costado, uno al sol y otro en sombra.
    b
      ..rect(x, y, w, h, _wall)
      ..rect(left ? x + w - sideW : x, y, sideW, h, _shade)
      ..rect(x - .5, base, w + 1, 1.5 * k, tone(.26, .1));
    if (kind == 0) {
      // Azotea con pretil y chimenea.
      b
        ..rect(x - k * .6, y - 1.2 * k, w + 1.2 * k, 1.6 * k, _wall)
        ..rect(x, y + .8 * k, w, 1, tone(.56, .2))
        ..rect(x + w * .66, y - 5 * k, 2.4 * k, 4 * k, _shade);
    } else {
      // Tejado a dos aguas, con hileras de tejas.
      final rh = 5.5 * k;
      for (var j = 0.0; j < rh; j++) {
        final inset = (1 - j / rh) * w * .3;
        for (var i = -1.5 * k + inset; i < w + 1.5 * k - inset; i++) {
          final tile = (i.round() + j.round()).isEven;
          b.put(x + i, y - rh + j, tile ? tone(.46, .22) : tone(.3, .14));
        }
      }
      b.rect(x - 1.5 * k, y, w + 3 * k, 1, tone(.16, .06));
    }
    final a = left ? x + 2 * k : x + sideW + 1.4 * k;
    _window(a, y + 3 * k);
    _window(a + 5 * k, y + 3 * k);
    b.rect(a + 1.4 * k, base - 5 * k, 2.8 * k, 5 * k, tone(.22, .1));
    if (k > .7) b.put(a + 3.4 * k, base - 2.4 * k, .8);
  }

  /// Ermita con cúpula y espadaña.
  void _chapel(double x, double drop) {
    final base = ground(x) + (drop + 4) * k, w = 13 * k, h = 14 * k;
    b.disc(x + w / 2, base - h, w * .42, 6.5 * k, tone(.34, .17));
    b.disc(
      x + w / 2 + look.side * 2 * k,
      base - h - 1.5 * k,
      w * .18,
      3 * k,
      tone(.62, .28),
    );
    b
      ..rect(x + w / 2 - .5, base - h - 10 * k, 1, 4 * k, tone(.12, .4))
      ..rect(x + w / 2 - 1.5 * k, base - h - 8.6 * k, 3 * k, 1, tone(.12, .4))
      ..rect(x, base - h, w, h, _wall)
      ..rect(look.side < 0 ? x + w * .7 : x, base - h, w * .3, h, _shade)
      ..rect(x - k, base - h, w + 2 * k, 1.4 * k, _wall)
      ..disc(x + w / 2, base - 4 * k, 2.2 * k, 3 * k, tone(.14, .06))
      ..rect(x + w / 2 - 2.2 * k, base - 4 * k, 4.4 * k, 4 * k, tone(.14, .06))
      ..disc(
        x + w / 2,
        base - h * .66,
        1.7 * k,
        1.7 * k,
        _lit(x, base) ? 1 : .2,
      );
  }

  void lighthouse() {
    final fx = lighthouseX(b), base = ground(fx) + 3 * k;
    final tower = _tower(b, noise), top = base - tower;
    // Casa del farero.
    b
      ..rect(fx + 5 * k, base - 11 * k, 17 * k, 11 * k, _wall)
      ..rect(fx + 5 * k, base - 11 * k, 17 * k, 1.6 * k, tone(.34, .16))
      ..rect(fx + 16 * k, base - 9.4 * k, 6 * k, 9.4 * k, _shade);
    _window(fx + 10 * k, base - 7 * k);
    // Torre que se estrecha, a franjas y redondeada por la luz.
    for (var y = top; y < base; y++) {
      final t = (y - top) / tower, half = (4.3 + t * 3) * k;
      final band = (t * 6).floor().isOdd;
      for (var x = -half; x <= half; x++) {
        final round = x / half * look.side;
        final v = band
            ? lerp(.17, .34, round * .5 + .5) * tone(1, .6)
            : (tone(.88, .6) + round * tone(.24, .2)).clamp(0.0, 1.0);
        b.put(fx + x, y, v);
      }
    }
    b
      ..rect(fx - 1.6 * k, base - 7 * k, 3.4 * k, 7 * k, tone(.12, .05))
      ..rect(
        fx - k,
        top + tower * .42,
        2.2 * k,
        3.6 * k,
        look.lamps > .3 ? 1 : .12,
      )
      ..rect(
        fx - k,
        top + tower * .1,
        2.2 * k,
        3 * k,
        look.lamps > .3 ? 1 : .12,
      );
    // Balcón, linterna y cúpula.
    b
      ..rect(fx - 6.5 * k, top - 1.5 * k, 13 * k, 2.2 * k, .06)
      ..rect(fx - 6.5 * k, top - 4.5 * k, 13 * k, 1, tone(.12, .2));
    for (var i = -6; i <= 6; i += 3) {
      b.rect(fx + i * k, top - 4.5 * k, 1, 3 * k, tone(.12, .2));
    }
    b
      ..rect(
        fx - 3.6 * k,
        top - 9.5 * k,
        7.2 * k,
        8 * k,
        look.lamps > .3 ? 1 : .66,
      )
      ..rect(fx - 3.6 * k, top - 9.5 * k, 1, 8 * k, .08)
      ..rect(fx + 3 * k, top - 9.5 * k, 1, 8 * k, .08)
      ..disc(fx, top - 9.5 * k, 5 * k, 4 * k, .08)
      ..rect(fx - 5 * k, top - 9.5 * k, 10 * k, 1.4 * k, .08);
    if (look.lamps <= .3) b.rect(fx, top - 8 * k, 1, 6 * k, .3);
    b.rect(fx, top - 17 * k, 1, 4 * k, .08);
  }

  /// Nieve posada donde la tierra acaba contra el cielo.
  void snow() {
    if (look.snow <= 0) return;
    final deep = (3.4 * k * look.snow).ceil(), w = b.width;
    for (var x = 0; x < w; x++) {
      var open = deep;
      for (var y = 0; y < hy; y++) {
        final p = y * w + x;
        if (b.tones[p] < 0) {
          open = deep;
        } else if (open > 0) {
          b.tones[p] = 1;
          open--;
        } else if (noise.at(x * 5, y * 7) > 1.05 - look.snow * .4) {
          b.tones[p] = math.max(b.tones[p], .9);
        }
      }
    }
  }
}

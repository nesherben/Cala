import 'dart:math' as math;

import '../noise.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';

/// El gato, sentado y mirando al mar.
const _cat = [
  '..#.......#.........',
  '..##.....##.........',
  '..###...###.........',
  '..#########.........',
  '.###########........',
  '.###########........',
  '.###########........',
  '.###########........',
  '..#########.........',
  '...#######..........',
  '...########.........',
  '...#########........',
  '..###########.......',
  '..############......',
  '..#############.....',
  '..##############....',
  '..##############....',
  '..###############...',
  '..###############...',
  '..###############...',
  '..###############...',
  '..###.##########....',
];

/// Capa final: hierbas, pitas y el gato, del color del panel de debajo.
void paintForeground(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  final w = b.width, h = b.height, k = b.unit;
  final breeze = math.sin(seconds * 1.1) * (.4 + s.wind / 30) * k;
  double top(num x) =>
      h -
      (9 + noise.soft(x * .9 / k, 100) * 12) * k -
      // El suelo sube hacia los lados y deja ver el mar en el centro.
      math.pow((x / w - .5).abs() * 2, 3) * 13 * k;
  for (var x = 0; x < w; x++) {
    final y0 = top(x).floor();
    for (var y = math.max(0, y0); y < h; y++) {
      b.tones[y * w + x] = 0;
    }
  }
  // Briznas: finas, torcidas y mecidas por el viento.
  final r = SceneRandom(2024);
  final blades = (w / k * .95).round();
  for (var i = 0; i < blades; i++) {
    final x = r.next() * w, tall = r.next();
    final length = (3 + tall * tall * tall * 17) * k;
    final lean = r.range(-.35, .35) * length;
    final y = top(x) + 2;
    for (var j = 0.0; j < length; j++) {
      final t = j / length;
      b.put(x + lean * t * t + breeze * t * t * tall * 2, y - j, 0);
    }
  }
  // Espigas altas a los lados.
  for (final (at, tall) in const [
    (.03, 40.0),
    (.075, 53.0),
    (.11, 36.0),
    (.155, 45.0),
    (.93, 34.0),
    (.965, 45.0),
  ]) {
    final x = at * w, y = top(x) + 2, length = tall * k;
    final bend = breeze * 1.6 + (at < .5 ? 2 : -2) * k;
    for (var j = 0.0; j < length; j++) {
      final t = j / length, px = x + bend * t * t;
      b.put(px, y - j, 0);
      if (t > .72) {
        final half = math.sin((t - .72) / .28 * math.pi) * 1.9 * k;
        b.rect(px - half, y - j, half * 2 + 1, 1, 0);
      }
    }
  }
  _agave(b, w * .27, top(w * .27) + 4 * k, 24 * k);
  _agave(b, w * .86, top(w * .86) + 4 * k, 19 * k);

  // La roca del gato.
  final cx = w * .64, cy = top(w * .64 + 8 * k) - 5 * k;
  b.disc(cx + 9 * k, cy + 9 * k, 30 * k, 13 * k, 0);
  final c = k * 1.3, y = cy - 25 * c;
  b.bitmap(_cat, cx, y, 0, k: c);
  final tail = math.sin(seconds * 1.3);
  for (var j = 0.0; j < 1; j += .05) {
    final a = j * 2.4;
    b.rect(
      cx + (13 + math.sin(a) * 9) * c,
      y + (20 - j * 13 + tail * j * j * 4) * c,
      math.max(1, 2.4 * c),
      math.max(1, 2 * c),
      0,
    );
  }
  // De noche se le ven los ojos, salvo cuando parpadea.
  if (s.night > .4 && seconds % 5 > .2) {
    b
      ..rect(cx + 3.4 * c, y + 5 * c, 1.6 * c, 1.6 * c, 1)
      ..rect(cx + 7.8 * c, y + 5 * c, 1.6 * c, 1.6 * c, 1);
  }
}

/// Pita: hojas en abanico, gruesas abajo y acabadas en punta.
void _agave(ToneBuffer b, double x, double y, double size) {
  for (var q = -6; q <= 6; q++) {
    final a = q / 6 * 1.25, length = size * (1 - (q / 6).abs() * .22);
    for (var j = 0.0; j < length; j++) {
      final t = j / length;
      final px = x + math.sin(a * (.75 + t * .4)) * j;
      final half = (1 - t) * size * .075;
      b.rect(px - half, y - math.cos(a * .8) * j, half * 2 + 1, 1, 0);
    }
  }
}

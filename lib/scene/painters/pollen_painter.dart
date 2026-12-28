import 'dart:math' as math;
import 'dart:typed_data';

import '../lcd.dart';
import '../noise.dart';
import '../scene_params.dart';

/// Cuántas motas hay con el polen al máximo.
const _most = 110;

/// Motas de polen, verdes y de un punto, sobre la imagen ya coloreada: es el único
/// color fuera de la paleta. En la pantalla LCD, grises. No vale para las imágenes de cinco colores.
void paintPollen(
  Uint32List pixels,
  int width,
  int height,
  SceneState s,
  double seconds,
) {
  // La lluvia y la nieve lo quitan del aire.
  final many = s.pollen * (1 - math.max(s.rain, s.snow)) * _most;
  if (many < .5) return;
  int mix(double day, double night) => lerp(day, night, s.night).round();
  int color(double r, double g, double b) {
    if (lcd) (r, g, b) = lcdTone(r, g, b);
    return 0xFF000000 |
        mix(b, b * .7) << 16 |
        mix(g, g * .72) << 8 |
        mix(r, r * .7);
  }

  final light = color(196, 240, 96), deep = color(110, 200, 60);
  final k = width / 225, blown = s.drift(seconds);
  // Semilla propia: no toca el orden de lo demás.
  final r = SceneRandom(9157);
  for (var i = 0; i < _most; i++) {
    final at = r.next(), up = r.next(), pace = r.next(), turn = r.next() * 40;
    if (i >= many) return;
    // Cada una a su aire: la lleva el viento y da tumbos sin seguir a las demás.
    final x =
        at * width +
        blown * (.35 + pace * .5) * k +
        (math.sin(seconds * (.5 + pace) + turn) * 9 +
                math.sin(seconds * (1.7 - pace * .8) + turn * 3) * 4) *
            k;
    final y =
        (.12 + up * .8) * height +
        (math.sin(seconds * (.35 + up * .5) + turn * 2) * 11 +
                math.sin(seconds * (1.3 + pace) + turn) * 3) *
            k;
    final px = (x % width).floor(), py = y.floor();
    if (px < 0 || px >= width || py < 0 || py >= height) continue;
    pixels[py * width + px] = i.isEven ? light : deep;
  }
}

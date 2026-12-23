import 'dart:math' as math;

import '../bitmaps.dart';
import '../noise.dart';
import '../scene_params.dart';
import '../scenery.dart';
import '../tone_buffer.dart';
import 'shore_painter.dart';

const _cat = [
  '..#...#.....',
  '..##.##.....',
  '..#####.....',
  '..#####.....',
  '...###......',
  '...####.....',
  '..######....',
  '..#######...',
  '..#######...',
  '..#######...',
];

/// Capa 13: hierba, agaves y gato, en el tono del fondo de la aplicación.
void paintForeground(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  final w = b.width, h = b.height;
  for (var x = 0; x < w; x++) {
    final top = (h - 9 - noise.at(x, 100) * 6 + (x > w * .62 ? 2 : 0)).toInt();
    final blade = noise.at(x * 37, x * 11) > .6 ? 3 + x * 7 % 4 : 0;
    for (var y = top - blade; y < h; y++) {
      b.put(x, y, 0);
    }
  }
  for (final at in const [.09, .44]) {
    final x = at * w;
    for (var q = -4; q <= 4; q++) {
      for (var j = 0; j < 15 - q.abs(); j++) {
        b.rect(
          x + q * j * .17 + math.sin(j * .2) * q * .5,
          h - 10 - j + q.abs() * j * .08,
          j < 8 ? 2 : 1,
          1,
          0,
        );
      }
    }
  }
  final x = (w * .7).toInt(), y = h - 24;
  b.rect(x - 10, y + 10, w, 14, 0);
  b.bitmap(_cat, x, y, 0);
  final tail = math.sin(seconds * 1.3) * 2;
  for (var j = 0; j < 9; j++) {
    b.put(
      x + 8 + j * .7 + (j > 5 ? tail * .5 : 0),
      y + 9 - j * (.35 + tail * .12),
      0,
    );
  }
  // De noche se le ven los ojos, salvo cuando parpadea.
  if (s.night > .4 && seconds % 5 > .2) {
    b.put(x + 3, y + 2, 1);
    b.put(x + 5, y + 2, 1);
  }
}

/// Capa 14: lluvia con salpicaduras, o nieve que cuaja en el acantilado.
void paintPrecipitation(
  ToneBuffer b,
  SceneState s,
  Noise noise,
  List<Drop> drops,
  double seconds,
) {
  final w = b.width, h = b.height, hy = b.horizon;
  if (s.rain > .05) {
    final slant = (s.wind / 40).clamp(.1, 1.1);
    for (var q = 0; q < drops.length * s.rain; q++) {
      final d = drops[q];
      final y = (d.b * h + seconds * (90 + d.c * 60)) % (h + 10) - 8;
      final x = (d.a * w * 1.4 - y * slant + w * 2) % (w * 1.4);
      if (y < h - 8) {
        for (var j = 0; j < 3 + d.c * 4; j++) {
          b.put(x - j * slant, y + j, d.c > .4 ? .95 : .65);
        }
      }
      if (q % 4 == 0) {
        final f = (seconds * 2 + d.c * 9) % 1;
        b.rect(
          (d.a * w).toInt() - f * 4,
          (hy + 6 + d.b * (h - hy - 20)).toInt(),
          f * 8 + 1,
          1,
          .85,
        );
      }
    }
  }
  if (s.snow > .05) {
    for (var q = 0; q < drops.length * s.snow; q++) {
      final d = drops[q];
      final y = (d.b * h + seconds * (10 + d.c * 14)) % h;
      final drift = math.sin(seconds + d.c * 9) * 5 + s.run(seconds) * .15;
      final x = (d.a * w + drift).remainder(w);
      final size = d.c > .7 ? 2 : 1;
      if (y < h - 6) b.rect(x, y, size, size, 1);
    }
    final fx = lighthouseX(b);
    for (var x = (w * .48).toInt(); x < w; x++) {
      if ((x - fx).abs() > 5) b.rect(x, cliffTop(b, noise, x), 1, 2, 1);
    }
  }
}

/// Capa 15: temperatura en dígitos de 5×7 a escala 4, con contorno oscuro.
void paintTemperature(ToneBuffer b, int temperature, int top, {int left = 9}) {
  const z = 4;
  final glyphs = [
    if (temperature < 0) minusBitmap,
    for (final c in '${temperature.abs()}'.codeUnits) digitBitmaps[c - 48],
    degreeBitmap,
  ];
  for (final outline in const [true, false]) {
    var x = left;
    for (final g in glyphs) {
      for (var j = 0; j < g.length; j++) {
        for (var i = 0; i < g[j].length; i++) {
          if (g[j][i] != '1') continue;
          final px = x + i * z, py = top + j * z;
          if (outline) {
            b.rect(px - 1, py - 1, z + 3, z + 3, 0);
          } else {
            b.rect(px, py, z, z, 1);
          }
        }
      }
      x += (g[0].length + 1) * z;
    }
  }
}

import 'dart:math' as math;

import '../noise.dart';
import '../scene_params.dart';
import '../scenery.dart';
import '../tone_buffer.dart';

/// Capa 1: degradado del cielo, con bancos de nubes cuanto más cubierto.
void paintSky(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  final night = s.night, w = b.width, k = b.unit;
  final drift = (seconds * .8 + s.run(seconds) / 9) / k;
  final heavy = smoothstep(.35, .95, s.cloud);
  final amount = .1 + heavy * .62, darken = heavy * .07;
  final sx = .55 / k, sy = 1.7 / k;
  for (var y = 0; y < b.horizon; y++) {
    final g = y / b.horizon;
    final base = lerp(
      lerp(.27, .76, math.pow(g, 1.25).toDouble()),
      lerp(.04, .5, math.pow(g, 1.6).toDouble()),
      night,
    );
    final row = y * w, v = y * sy;
    // Los bancos se aplastan hacia el horizonte.
    final reach = amount * (.55 + .45 * g);
    for (var x = 0; x < w; x++) {
      final n = noise.soft((x + drift) * sx, v + heavy * 20);
      b.tones[row + x] = (base + (n - .5) * reach - darken).clamp(0.0, .9);
    }
  }
}

/// Capa 2: estrellas, solo de noche y con pocas nubes.
void paintStars(ToneBuffer b, SceneState s, List<Star> stars, double seconds) {
  final show = smoothstep(.3, .7, s.night);
  if (show <= 0 || s.cloud >= .8) return;
  final count = (stars.length * math.min(1, b.unit * 1.1)).round();
  for (final star in stars.take(count)) {
    final twinkle = math.sin(seconds * 1.5 + star.z * 40);
    if (star.z < s.cloud || twinkle < -.75) continue;
    final x = (star.x * b.width).floor();
    final y = (star.y * star.y * b.horizon * .85).floor();
    b.add(x, y, (star.z > .6 ? .9 : .55) * show);
    // Las más brillantes, con destello en cruz.
    if (star.z > .93 && b.unit > .55) {
      final arm = twinkle > .3 ? 2 : 1;
      for (var i = 1; i <= arm; i++) {
        final tone = (i == 1 ? .65 : .4) * show;
        b
          ..add(x - i, y, tone)
          ..add(x + i, y, tone)
          ..add(x, y - i, tone)
          ..add(x, y + i, tone);
      }
    }
  }
}

/// Capa 4: cúmulos, más y más rápidos con nubes y viento.
void paintClouds(ToneBuffer b, SceneState s, Scenery scenery, double seconds) {
  final sprites = scenery.spritesFor(b.unit);
  // Las últimas aún se están formando: así ninguna aparece de golpe.
  final many = math.min(s.cloud * 13, scenery.clouds.length + 3.0);
  final wet = math.max(s.rain, s.snow * .6);
  final top = lerp(lerp(1, .74, wet), .46, s.night * .85);
  final low = lerp(lerp(.7, .4, wet), .2, s.night * .85);
  final run = seconds * .5 + s.run(seconds) / 14;
  for (var i = 0; i < many && i < scenery.clouds.length; i++) {
    final c = scenery.clouds[i], solid = math.min(1.0, (many - i) / 3);
    final sprite = sprites[c.sprite];
    final span = b.width + sprite.width * 2;
    final left = ((c.x * span + run * c.speed * b.unit) % span - sprite.width)
        .round();
    final y0 = (b.horizon * (.2 + c.y * .42)).round() - sprite.height ~/ 2;
    for (var y = 0; y < sprite.height; y++) {
      final py = y0 + y;
      if (py < 0 || py >= b.horizon) continue;
      final from = math.max(0, -left);
      final to = math.min(sprite.width, b.width - left);
      for (var x = from; x < to; x++) {
        final v = sprite.shade[y * sprite.width + x];
        if (v < 0) continue;
        final p = py * b.width + left + x;
        b.tones[p] = lerp(b.tones[p], lerp(low, top, v), solid);
      }
    }
  }
}

/// Un rayo cada 7 s aproximadamente, sin destello de pantalla.
void paintLightning(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  if (s.storm <= .5 || seconds % 7 >= .22) return;
  final t = seconds.toInt();
  final r = SceneRandom(t * 131 + 17);
  void bolt(double x, double y, double to, double width) {
    while (y < to) {
      final nx = x + r.range(-7, 7) * b.unit, ny = y + r.range(4, 11) * b.unit;
      b.line(x, y, nx, math.min(ny, to), 1, thick: width);
      if (width > 1 && r.next() < .3) {
        bolt(nx, ny, math.min(to, ny + 34 * b.unit), 1);
      }
      x = nx;
      y = ny;
    }
  }

  bolt(b.width * r.range(.12, .5), b.horizon * .22, b.horizon * 1.0, 2);
}

/// Gaviotas a lo lejos, de día y sin lluvia. Cuando no toca, se van volando.
void paintGulls(ToneBuffer b, SceneState s, double seconds) {
  final away = smoothstep(.1, .8, s.night + s.rain + s.snow + s.fog);
  if (away >= 1 || b.unit < .5) return;
  final cx = b.width * (.42 + .1 * math.sin(seconds * .05));
  final cy = b.horizon * (.5 - away * .7);
  for (final (x, y, phase) in const [
    (0.0, 0.0, 0.0),
    (13.0, -6.0, 1.7),
    (22.0, 3.0, 3.1),
    (-11.0, 7.0, 4.4),
  ]) {
    final px = cx + x * b.unit + math.sin(seconds * .3 + phase) * 4;
    final py = cy + y * b.unit + math.cos(seconds * .4 + phase) * 2;
    final up = math.sin(seconds * 5 + phase) > 0 ? 1.0 : 0.0;
    final span = 3.2 * b.unit;
    b
      ..line(px - span, py - up * 1.5, px, py + 1, .12)
      ..line(px, py + 1, px + span, py - up * 1.5, .12);
  }
}

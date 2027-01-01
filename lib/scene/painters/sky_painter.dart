import 'dart:math' as math;

import '../noise.dart';
import '../scene_params.dart';
import '../scenery.dart';
import '../tone_buffer.dart';
import 'orb_painter.dart';

/// Capa 1: degradado del cielo, con bancos de nubes cuanto más cubierto.
void paintSky(ToneBuffer b, SceneState s, Noise noise) {
  final night = s.night, w = b.width, k = b.unit, tones = b.tones;
  final heavy = smoothstep(.35, .95, s.cloud);
  final amount = .1 + heavy * .62,
          // De noche, las nubes son algo más claras que el cielo: si no, arriba queda negro.
          darken =
          heavy * lerp(.07, -.03, night);
  final sx = .55 / k, sy = 1.7 / k;
  final dirty = 1 - s.smog * lerp(.3, .2, night);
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
    final (:above, :below, :part) = noise.row(v);
    for (var x = 0; x < w; x++) {
      final n = noise.softIn(x * sx, above, below, part);
      final tone = (base + (n - .5) * reach - darken) * dirty;
      tones[row + x] = tone < 0
          ? 0
          : tone > .9
          ? .9
          : tone;
    }
  }
}

/// Capa 2: estrellas, solo de noche y con pocas nubes.
void paintStars(ToneBuffer b, SceneState s, List<Star> stars) {
  final show = smoothstep(.3, .7, s.night) * (1 - s.smog * .7);
  if (show <= 0 || s.cloud >= .8) return;
  final count = (stars.length * math.min(1, b.unit * 1.1)).round();
  for (final star in stars.take(count)) {
    if (star.z < s.cloud) continue;
    final x = (star.x * b.width).floor();
    final y = (star.y * star.y * b.horizon * .85).floor();
    b.add(x, y, (star.z > .6 ? .9 : .55) * show);
    // Las más brillantes, con destello en cruz.
    if (star.z > .93 && b.unit > .55) {
      final arm = star.z > .96 ? 2 : 1;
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

/// Capa 4: cúmulos quietos, más cuantas más nubes, con el lado del sol más claro.
void paintClouds(ToneBuffer b, SceneState s, Scenery scenery, Glow? glow) {
  final power = lightPower(glow) * lerp(.16, .1, s.night);
  final sprites = scenery.spritesFor(b.unit);
  // Las últimas aún se están formando: así ninguna aparece de golpe.
  final many = math.min(s.cloud * 13, scenery.clouds.length + 3.0);
  final wet = math.max(s.rain, s.snow * .6);
  final top = lerp(lerp(1, .74, wet), .46, s.night * .85);
  final low = lerp(lerp(.7, .4, wet), .2, s.night * .85);
  for (var i = 0; i < many && i < scenery.clouds.length; i++) {
    final c = scenery.clouds[i],
            // La niebla las deshace.
            solid =
            math.min(1.0, (many - i) / 3) * (1 - .65 * s.fog);
    final sprite = sprites[c.sprite];
    final span = b.width + sprite.width * 2;
    final left = (c.x * span - sprite.width).round();
    final y0 = (b.horizon * (.2 + c.y * .42)).round() - sprite.height ~/ 2;
    for (var y = 0; y < sprite.height; y++) {
      final py = y0 + y;
      if (py < 0 || py >= b.horizon) continue;
      final side = glow == null
          ? 0.0
          : sideLight(b, glow.x, power, left + sprite.width / 2);
      final from = math.max(0, -left);
      final to = math.min(sprite.width, b.width - left);
      for (var x = from; x < to; x++) {
        final v = sprite.shade[y * sprite.width + x];
        if (v < 0) continue;
        final p = py * b.width + left + x;
        b.tones[p] = lerp(
          b.tones[p],
          (lerp(low, top, v) + (x / sprite.width * 2 - 1) * side).clamp(0, 1),
          solid,
        );
      }
    }
  }
}

/// Un rayo cada 7 s aproximadamente, sin destello de pantalla.
///
/// Sale por detrás de [land].
void paintLightning(
  ToneBuffer b,
  SceneState s,
  ToneBuffer land,
  double seconds,
) {
  if (s.storm <= .5 || seconds % 7 >= .22) return;
  final t = seconds.toInt();
  final r = SceneRandom(t * 131 + 17);
  void bolt(double x, double y, double to, double width) {
    while (y < to) {
      final nx = x + r.range(-7, 7) * b.unit, ny = y + r.range(4, 11) * b.unit;
      final n = (math.min(ny, to) - y).ceil();
      for (var i = 0; i <= n; i++) {
        final py = (y + i).floor(), px = x + (nx - x) * i / math.max(1, n);
        for (var j = 0; j < width; j++) {
          final column = (px + j).floor().clamp(0, b.width - 1);
          if (py < b.horizon && land.tones[py * b.width + column] < 0) {
            b.put(column, py, 1);
          }
        }
      }
      if (width > 1 && r.next() < .3) {
        bolt(nx, ny, math.min(to, ny + 34 * b.unit), 1);
      }
      x = nx;
      y = ny;
    }
  }

  bolt(b.width * r.range(.12, .5), b.horizon * .22, b.horizon * 1.0, 2);
}

/// Gaviotas que cruzan el cielo a lo lejos, por detrás de [land]. Baten las alas a
/// ratos y planean el resto. Se desvanecen de noche y con mal tiempo.
void paintGulls(ToneBuffer b, SceneState s, ToneBuffer land, double seconds) {
  final away = smoothstep(.1, .8, s.night + s.rain + s.snow + s.fog);
  if (away >= 1 || b.unit < .5) return;
  final k = b.unit, span = (3.2 * k).round();
  // Salen por un lado y vuelven a entrar por el otro.
  final lap = b.width + 90 * k;
  for (final (i, (x, y)) in const [
    (0.0, 0.0),
    (13.0, -6.0),
    (22.0, 3.0),
    (-11.0, 7.0),
  ].indexed) {
    // En el reloj, que repite un trozo corto, aletean sin avanzar.
    // En dos parejas, a media vuelta una de otra: así casi siempre hay alguna.
    final fly =
        b.width * .44 +
        (x + (b.round ? 0 : seconds - 4) * 4.5 + 45) * k +
        (i < 2 ? 0 : lap / 2);
    final px = (fly % lap - 45 * k + math.sin(seconds * .5 + i * 2) * 3 * k)
        .round();
    final py =
        (b.horizon * .5 +
                (y + math.sin(seconds * .37 + i * 1.7) * 5) * k +
                math.sin(seconds * .13) * b.horizon * .08)
            .round();
    final flaps = smoothstep(-.4, .2, math.sin(seconds * .8 + i * 1.9));
    final lift = .35 + (math.sin(seconds * 9 + i * 2.3) * .75 - .1) * flaps;
    for (var j = -span; j <= span; j++) {
      final gx = px + j, gy = (py - j.abs() * lift).round();
      if (gx < 0 || gx >= b.width || gy < 0 || gy >= b.horizon) continue;
      if (land.tones[gy * b.width + gx] >= 0) continue;
      b.add(gx, gy, -.5 * (1 - away));
    }
  }
}

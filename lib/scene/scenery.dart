import 'dart:math' as math;
import 'dart:typed_data';

import 'noise.dart';

typedef Star = ({double x, double y, double z});
typedef Drop = ({double a, double b, double c});

/// Una nube ya dibujada: de 0 (sombra) a 1 (luz), y negativo donde no hay.
class CloudSprite {
  CloudSprite(SceneRandom r, Noise noise, double size)
    : width = (size * 2.6).round(),
      height = size.round() {
    shade = Float32List(width * height);
    // Montones de bolas sobre una base plana, más altas en el centro.
    final puffs = [
      for (var i = 0; i < 11; i++)
        () {
          final u = (i + .5) / 11, bump = math.sin(u * math.pi);
          final radius = size * (.13 + .24 * bump * r.range(.6, 1));
          return (
            x: width * (.08 + .84 * u),
            y: height - radius * .7 - size * .42 * bump * r.next(),
            r: radius,
          );
        }(),
    ];
    final ox = r.range(0, 200), oy = r.range(0, 200), grain = 30 / size;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final n = noise.soft(ox + x * 2.2 * grain, oy + y * 2.8 * grain) - .5;
        var inside = -1.0, light = 0.0;
        for (final p in puffs) {
          final dx = (x - p.x) / p.r, dy = (y - p.y) / p.r;
          final d = 1 - math.sqrt(dx * dx + dy * dy) + n * .55;
          if (d > inside) {
            inside = d;
            light = .62 - dy * .42 - dx * .1;
          }
        }
        // La base se deshace en jirones.
        final base = y > height * (.9 + n * .25);
        shade[y * width + x] = inside < 0 || base
            ? -1
            : (light + n * .55 - y / height * .22).clamp(0.0, 1.0);
      }
    }
  }

  final int width, height;
  late final Float32List shade;
}

typedef Cloud = ({double x, double y, double speed, int sprite});

/// Todo lo aleatorio de la escena, sacado una sola vez.
class Scenery {
  factory Scenery() {
    final r = SceneRandom();
    final noise = Noise(r);
    return Scenery._(
      noise,
      [for (var i = 0; i < 150; i++) (x: r.next(), y: r.next(), z: r.next())],
      [
        for (var i = 0; i < 10; i++)
          (
            x: (i * .381 + .12) % 1,
            y: r.next(),
            speed: r.range(.7, 1.4),
            sprite: i % 5,
          ),
      ],
      [for (var i = 0; i < 190; i++) (a: r.next(), b: r.next(), c: r.next())],
    );
  }

  Scenery._(this.noise, this.stars, this.clouds, this.drops);

  final Noise noise;
  final List<Star> stars;
  final List<Cloud> clouds;
  final List<Drop> drops;

  final _sprites = <int, List<CloudSprite>>{};

  /// Las nubes al tamaño de la escena, en [unit].
  List<CloudSprite> spritesFor(double unit) =>
      _sprites.putIfAbsent((unit * 50).round(), () {
        final r = SceneRandom(91);
        return [
          for (final size in const [27.0, 21.0, 32.0, 17.0, 24.0])
            CloudSprite(r, noise, math.max(8, size * unit)),
        ];
      });
}

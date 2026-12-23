import 'noise.dart';

typedef Star = ({double x, double y, double z});
typedef Puff = ({double x, double y, double r});
typedef Cloud = ({double x, double y, double scale, List<Puff> puffs});
typedef Drop = ({double a, double b, double c});

/// Todo lo aleatorio de la escena, sacado una sola vez y siempre en el mismo
/// orden que el prototipo: ruido, estrellas, nubes y gotas.
class Scenery {
  factory Scenery() {
    final r = SceneRandom();
    final noise = Noise(r);
    final stars = [
      for (var i = 0; i < 70; i++) (x: r.next(), y: r.next(), z: r.next()),
    ];
    final clouds = [
      for (var i = 0; i < 9; i++)
        (
          x: r.next(),
          y: .1 + r.next() * .7,
          scale: .7 + r.next() * .8,
          puffs: [
            for (var k = 0; k < 6; k++)
              (x: (k - 2.5) * 6, y: -r.next() * 5, r: 4 + r.next() * 4),
          ],
        ),
    ];
    final drops = [
      for (var i = 0; i < 150; i++) (a: r.next(), b: r.next(), c: r.next()),
    ];
    return Scenery._(noise, stars, clouds, drops);
  }

  const Scenery._(this.noise, this.stars, this.clouds, this.drops);

  final Noise noise;
  final List<Star> stars;
  final List<Cloud> clouds;
  final List<Drop> drops;
}

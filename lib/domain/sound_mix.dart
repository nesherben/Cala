import '../scene/scene_params.dart';
import 'sky_kind.dart';

/// Las capas de sonido de la cala. Los nombres son los de `Ambience.kt`.
enum SoundLayer { waves, wind, rain, crickets, thunder, horn }

/// Cuánto suena cada capa, de 0 a 1, con el tiempo que enseña la escena. Las que no
/// suenan no salen. [celsius] es la temperatura de esa hora.
Map<SoundLayer, double> soundMix(SceneParams p, {double? celsius}) {
  final middle = p.hour + .5;
  final night = middle < p.sunrise || middle > p.sunset;
  final open = p.sky == SkyKind.clear || p.sky == SkyKind.partly;
  final breeze = smoothstep(8, 60, p.windKmh);
  // Tierra adentro, el agua apenas se oye.
  final shore = p.land.coast ? 1.0 : .35;
  final mix = {
    // El mar no falta nunca; la nieve y la niebla lo apagan.
    SoundLayer.waves:
        shore *
        switch (p.sky) {
          SkyKind.storm => .75,
          SkyKind.snow || SkyKind.fog => .3,
          _ => .45 + .25 * breeze,
        },
    SoundLayer.wind: switch (p.sky) {
      SkyKind.storm => .55 + .35 * breeze,
      SkyKind.snow => .35 + .5 * breeze,
      _ => .85 * breeze,
    },
    SoundLayer.rain: switch (p.sky) {
      SkyKind.storm => 1.0,
      SkyKind.rain => .75,
      _ => .0,
    },
    // Con frío o viento, los grillos callan.
    SoundLayer.crickets: night && open && breeze < .4 && (celsius ?? 0) >= 12
        ? .7
        : .0,
    SoundLayer.thunder: p.sky == SkyKind.storm ? 1.0 : .0,
    SoundLayer.horn: p.sky == SkyKind.fog && p.land.coast ? .6 : .0,
  };
  return {
    for (final MapEntry(:key, :value) in mix.entries)
      if (value > .02) key: value,
  };
}

import '../domain/feast.dart';
import 'cat_play.dart';
import 'palettes.dart';
import 'scene_engine.dart';
import 'scene_params.dart';

/// La escena quieta, para compartirla, con todo lo que en la app se ve en movimiento: Cala
/// con lo que lleve según el tiempo, el rayo, la estrella fugaz o la mariposa.
ScenePalette paintSnapshot(
  SceneEngine engine,
  SceneParams params, {
  TemperatureLabel? temperature,
}) {
  final state = SceneState()..advance(params, snap: true);
  return engine.render(
    state,
    snapshotMoment(state),
    temperature: temperature,
    play: CatPlay(),
    motes: true,
  );
}

/// Lo que sale solo a ratos: el segundo en que se ve, según lo que haya. Elegidos para que
/// el rayo, los fuegos y la estrella no queden detrás de los grados.
double snapshotMoment(SceneState s) {
  // El rayo, cada siete segundos.
  if (s.storm > .5) return 35.1;
  if (s.dress > .5 && s.night > .6) {
    if (s.has(Decor.shootingStars)) return 23.15;
    if (s.has(Decor.fireworks)) return 34;
  }
  // La mariposa, posada.
  if (s.fair > .5 && s.night < .3 && s.mask < .5 && s.smog < .5) return 10;
  // El estornudo, si hay polen.
  if (s.pollen > .5 && s.mask < .5 && s.rain < .4) return 9.25;
  return 4;
}

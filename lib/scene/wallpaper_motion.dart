import 'dart:typed_data';

import 'cat_play.dart';
import 'detail.dart';
import 'scene_colors.dart';
import 'scene_engine.dart';
import 'scene_params.dart';
import 'snapshot.dart';

/// Una imagen del fondo en movimiento, con lo que lleva encima, más fino.
typedef WallpaperFrame = ({
  Uint32List pixels,
  List<Detail> details,
  SceneColors colors,
});

/// La escena de la aplicación en movimiento, a la medida de un fondo de pantalla de [width]
/// por [height] puntos.
class WallpaperMotion {
  WallpaperMotion(this.width, this.height)
    : _engine = SceneEngine(width, wallpaperRows(height)),
      _pixels = Uint32List(width * height);

  /// Las mismas dieciséis imágenes por segundo que en la aplicación.
  static const interval = Duration(milliseconds: 62);

  final int width, height;
  final SceneEngine _engine;

  /// Siempre la misma: una lista nueva en cada imagen hacía trabajar mucho a la memoria.
  final Uint32List _pixels;
  final _state = SceneState();
  final _play = CatPlay();
  double _seconds = 0;
  bool _fresh = true;

  /// La imagen siguiente, [dt] segundos después; sus puntos valen hasta pedir otra. De una hora a otra se pasa poco a poco; de
  /// un paisaje a otro, de golpe.
  WallpaperFrame step(SceneParams scene, double dt) {
    final snap = _fresh || scene.land != _state.land;
    _fresh = false;
    if (snap) {
      _state.advance(scene, snap: true);
    } else {
      _seconds += dt;
      final blown = dt * _state.wind;
      _state
        ..windRun = (_state.windRun ?? 0) + blown
        ..windDrift = (_state.windDrift ?? 0) + blown * _state.blow
        ..advance(scene);
      _play.tick(dt);
    }
    final colors = SceneColors(
      _engine.render(_state, _seconds, play: _play, motes: true),
    );
    return (
      pixels: wallpaperPixels(_engine, height, colors, into: _pixels),
      details: [..._engine.details],
      colors: colors,
    );
  }
}

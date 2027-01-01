import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/feast.dart';
import 'cat_play.dart';
import 'dither.dart';
import 'noise.dart';
import 'palettes.dart';
import 'scene_colors.dart';
import 'scene_engine.dart';
import 'scene_params.dart';

/// La escena quieta, para compartirla, con todo lo que en la app se ve en movimiento: Cala
/// con lo que lleve según el tiempo, el rayo, la estrella fugaz o la mariposa.
///
/// Con [SceneEngine.details] encima.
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
  // La mariposa o, de noche, la luciérnaga, posada.
  final visit = s.night < .3 || s.night > .7;
  if (s.fair > .5 && visit && s.mask < .5 && s.smog < .5) return 10;
  // El estornudo, si hay polen.
  if (s.pollen > .5 && s.mask < .5 && s.rain < .4) return 9.25;
  return 4;
}

/// Filas que ocupa la escena en un fondo de pantalla de [height]. Debajo va el suelo, donde
/// el móvil pone el buscador y los iconos fijos: así no tapan a Cala.
int wallpaperRows(int height) => (height * .77).round();

/// Lo dibujado en [engine], con el suelo hasta completar [height] filas: vetas suaves y
/// matas sueltas en los dos tonos más oscuros, para que no quede vacío ni estorbe. Con
/// [into], se escribe ahí en vez de en una lista nueva.
Uint32List wallpaperPixels(
  SceneEngine engine,
  int height,
  SceneColors colors, {
  Uint32List? into,
}) {
  // La escena sale en RGBA de bytes; en enteros, el rojo es el byte bajo.
  int ink(int i) {
    final c = colors.argb[i];
    return 0xFF000000 | (c & 255) << 16 | (c >> 8 & 255) << 8 | (c >> 16 & 255);
  }

  final w = engine.width, top = engine.height, light = ink(1);
  final out = (into ?? Uint32List(w * height))
    ..fillRange(w * top, w * height, ink(0))
    ..setAll(0, engine.pixels);
  for (final p in _ground(w, top, height)) {
    out[p] = light;
  }
  return out;
}

/// El último suelo calculado: el fondo animado lo pide en cada imagen.
((int, int, int), List<int>)? _lastGround;

/// Los puntos claros del suelo, que no dependen de la hora ni del tiempo.
List<int> _ground(int w, int top, int height) {
  final size = (w, top, height);
  if (_lastGround case (final last, final points) when last == size) {
    return points;
  }
  final out = <int>{};
  final noise = Noise(SceneRandom(11));
  for (var y = top; y < height; y++) {
    // Empieza poco a poco: Cala se apoya en lo oscuro.
    final fade = math.min(1.0, (y - top) / 16);
    for (var x = 0; x < w; x++) {
      final vein = noise.at(x, y * 4) - .42;
      if (vein * fade > bayerAt(x, y)) out.add(y * w + x);
    }
  }
  final random = SceneRandom(23);
  void put(int x, int y) {
    if (x >= 0 && x < w && y >= top && y < height) out.add(y * w + x);
  }

  for (var i = 0; i < w ~/ 13; i++) {
    final x = random.range(4, w - 4).round();
    final y = random.range(top + 9, height.toDouble()).round();
    final tall = random.range(3, 6).round();
    for (var u = 0; u < tall; u++) {
      put(x, y - u);
      if (u < tall - 1) {
        put(x - 1 - u ~/ 2, y - u);
        put(x + 1 + u ~/ 2, y - u);
      }
    }
  }
  final points = out.toList();
  _lastGround = (size, points);
  return points;
}

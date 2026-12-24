import 'dart:typed_data';

import 'dither.dart';

/// El paso de una ciudad o un paisaje a otro: la escena se vacía y el dibujo nuevo se
/// construye desde abajo, punto a punto. Nunca se ven dos dibujos a la vez.
class PixelSweep {
  /// [empty] es el color liso del que sale, en RGBA.
  PixelSweep(this.empty, this.width, int length) : pixels = Uint32List(length);

  /// Doce imágenes: tres cuartos de segundo.
  static const steps = 12;

  /// Alto del borde tramado, respecto a la escena.
  static const edge = .7;

  /// Cuánto se ha construido ya la fila [y] de [height], entre 0 y 1: se compara con
  /// `bayerAt`. Va de 0 a 1 con [done], y de abajo arriba.
  static double reach(double done, int y, int height) =>
      (done * (1 + edge) - (height - 1 - y) / height) / edge;

  final int width;
  final int empty;

  /// Lo que se ve, en RGBA.
  final Uint32List pixels;
  double _done = 0;
  bool get isOver => _done >= 1;

  /// Avanza una imagen hacia [now].
  void advance(Uint32List now) {
    _done += 1 / steps;
    final height = now.length ~/ width;
    for (var y = 0, i = 0; y < height; y++) {
      final built = reach(_done, y, height);
      for (var x = 0; x < width; x++, i++) {
        pixels[i] = built > bayerAt(x, y) ? now[i] : empty;
      }
    }
  }
}

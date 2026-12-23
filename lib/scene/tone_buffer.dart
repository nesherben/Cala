import 'dart:typed_data';

/// Imagen pequeña de tonos entre 0 (oscuro) y 1 (claro), sin colores.
class ToneBuffer {
  ToneBuffer(this.width, this.height)
    : tones = Float32List(width * height),
      horizon = (height * .62).round();

  final int width, height;

  /// Fila del horizonte.
  final int horizon;
  final Float32List tones;

  void put(int x, int y, double tone) {
    if (x >= 0 && x < width && y >= 0 && y < height) {
      tones[y * width + x] = tone;
    }
  }

  void add(int x, int y, double amount) {
    if (x >= 0 && x < width && y >= 0 && y < height) {
      final p = y * width + x;
      tones[p] = (tones[p] + amount).clamp(0.0, 1.0);
    }
  }
}

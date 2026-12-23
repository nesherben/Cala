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

  /// Las coordenadas con decimales se truncan, como hace el prototipo.
  void put(num px, num py, double tone) {
    final x = px.toInt(), y = py.toInt();
    if (x >= 0 && x < width && y >= 0 && y < height) {
      tones[y * width + x] = tone;
    }
  }

  void add(num px, num py, double amount) {
    final x = px.toInt(), y = py.toInt();
    if (x >= 0 && x < width && y >= 0 && y < height) {
      final p = y * width + x;
      tones[p] = (tones[p] + amount).clamp(0.0, 1.0);
    }
  }

  void rect(num x, num y, num w, num h, double tone) {
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        put(x + i, y + j, tone);
      }
    }
  }

  /// Dibuja las `#` o los `1` de un mapa de bits.
  void bitmap(List<String> rows, num x, num y, double tone) {
    for (var j = 0; j < rows.length; j++) {
      for (var i = 0; i < rows[j].length; i++) {
        final c = rows[j][i];
        if (c == '#' || c == '1') put(x + i, y + j, tone);
      }
    }
  }
}

import 'dart:typed_data';

/// Generador con semilla fija: el paisaje sale siempre igual.
///
/// El orden de las llamadas importa. El prototipo saca primero el ruido, luego
/// las estrellas, las nubes y las gotas; hay que respetarlo al añadir capas.
class SceneRandom {
  int _seed = 7;

  double next() {
    _seed = (_seed * 16807) % 2147483647;
    return _seed / 2147483647;
  }
}

/// Ruido suave de 128×128 que se repite por los bordes.
class Noise {
  Noise(SceneRandom random) {
    for (final (step, amount) in const [(32, .5), (16, .3), (8, .2)]) {
      final m = size ~/ step;
      final grid = List.generate(m * m, (_) => random.next());
      double at(int i, int j) => grid[(j % m) * m + i % m];
      for (var y = 0; y < size; y++) {
        for (var x = 0; x < size; x++) {
          final gx = x ~/ step, gy = y ~/ step;
          final u = _smooth(x % step / step), v = _smooth(y % step / step);
          final top = _lerp(at(gx, gy), at(gx + 1, gy), u);
          final bottom = _lerp(at(gx, gy + 1), at(gx + 1, gy + 1), u);
          _values[y * size + x] += amount * _lerp(top, bottom, v);
        }
      }
    }
  }

  static const size = 128;
  final _values = Float32List(size * size);

  double at(int x, int y) => _values[(y & 127) * size + (x & 127)];

  static double _smooth(double t) => t * t * (3 - 2 * t);
  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}

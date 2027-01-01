import 'dart:typed_data';

/// Generador con semilla fija: el paisaje sale siempre igual.
class SceneRandom {
  SceneRandom([this._seed = 7]);

  int _seed;

  double next() {
    _seed = (_seed * 16807) % 2147483647;
    return _seed / 2147483647;
  }

  double range(double a, double b) => a + (b - a) * next();
}

/// Dónde empiezan las dos filas entre las que cae un punto, y cuánto hay de una a otra.
typedef NoiseRow = ({int above, int below, double part});

/// Ruido suave de 256×256, de 0 a 1, que se repite por los bordes.
class Noise {
  Noise(SceneRandom random) {
    for (final (step, amount) in const [
      (64, .42),
      (32, .26),
      (16, .16),
      (8, .1),
      (4, .06),
    ]) {
      final m = size ~/ step;
      final grid = [for (var i = 0; i < m * m; i++) random.next()];
      double at(int i, int j) => grid[(j % m) * m + i % m];
      for (var y = 0; y < size; y++) {
        final gy = y ~/ step, v = _smooth(y % step / step);
        for (var x = 0; x < size; x++) {
          final gx = x ~/ step, u = _smooth(x % step / step);
          final top = _lerp(at(gx, gy), at(gx + 1, gy), u);
          final bottom = _lerp(at(gx, gy + 1), at(gx + 1, gy + 1), u);
          _values[y * size + x] += amount * _lerp(top, bottom, v);
        }
      }
    }
    // Se estira hasta ocupar de 0 a 1.
    var low = 1.0, high = 0.0;
    for (final v in _values) {
      if (v < low) low = v;
      if (v > high) high = v;
    }
    for (var i = 0; i < _values.length; i++) {
      _values[i] = (_values[i] - low) / (high - low);
    }
  }

  static const size = 256;
  final _values = Float32List(size * size);

  double at(int x, int y) => _values[(y & 255) * size + (x & 255)];

  /// Entre puntos, para que lo que se mueve despacio no vaya a saltos.
  double soft(double x, double y) {
    final x0 = x.floor(), y0 = y.floor();
    final u = x - x0, v = y - y0;
    final top = _lerp(at(x0, y0), at(x0 + 1, y0), u);
    return _lerp(top, _lerp(at(x0, y0 + 1), at(x0 + 1, y0 + 1), u), v);
  }

  /// La fila [y], para pedir con [softIn] muchos puntos seguidos: da lo mismo que [soft] y
  /// cuesta bastante menos.
  NoiseRow row(double y) {
    final y0 = y.floor();
    return (
      above: (y0 & 255) * size,
      below: ((y0 + 1) & 255) * size,
      part: y - y0,
    );
  }

  @pragma('vm:prefer-inline')
  double softIn(double x, int above, int below, double part) {
    final x0 = x.floor(), u = x - x0;
    final i = x0 & 255, j = (x0 + 1) & 255, v = _values;
    final a = v[above + i], c = v[below + i];
    final top = a + (v[above + j] - a) * u;
    return top + (c + (v[below + j] - c) * u - top) * part;
  }

  static double _smooth(double t) => t * t * (3 - 2 * t);
  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}

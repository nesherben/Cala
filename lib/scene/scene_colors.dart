import 'dart:math' as math;

import 'palettes.dart';

/// Los cinco colores de la escena en formato 0xAARRGGBB, para la interfaz y el
/// widget. Se comparan por valor: la paleta llega 16 veces por segundo y casi
/// siempre es la misma.
class SceneColors {
  SceneColors(ScenePalette p) : argb = [for (var i = 0; i < 5; i++) p.argb(i)];

  final List<int> argb;

  /// Color 3, aclarado lo justo para leerse sobre el 0 (contraste 4,5:1).
  late final int soft = _readable();

  int _readable() {
    for (var t = 0.0; t < 1; t += .1) {
      final c = _mix(argb[3], argb[4], t);
      if (contrast(c, argb[0]) >= 4.5) return c;
    }
    return argb[4];
  }

  static int _mix(int a, int b, double t) {
    var out = 0xFF;
    for (final shift in const [16, 8, 0]) {
      final x = a >> shift & 255, y = b >> shift & 255;
      out = out << 8 | (x + (y - x) * t).round();
    }
    return out;
  }

  /// Contraste WCAG entre dos colores opacos.
  static double contrast(int a, int b) {
    double light(int c) {
      double part(int shift) {
        final v = (c >> shift & 255) / 255;
        return v <= .04045
            ? v / 12.92
            : math.pow((v + .055) / 1.055, 2.4).toDouble();
      }

      return .2126 * part(16) + .7152 * part(8) + .0722 * part(0);
    }

    final x = light(a), y = light(b);
    return (math.max(x, y) + .05) / (math.min(x, y) + .05);
  }

  @override
  bool operator ==(Object other) {
    if (other is! SceneColors) return false;
    for (var i = 0; i < 5; i++) {
      if (other.argb[i] != argb[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(argb);
}

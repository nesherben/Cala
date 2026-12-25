import 'dart:typed_data';

import 'palettes.dart';

/// Un punto de detalle, más fino que los de la escena: dos por celda. Va encima de todo.
///
/// El dibujo al que pertenece está en [x], [y], en celdas; [dx], [dy] es su sitio dentro
/// de él, en puntos finos, e [ink], uno de los cinco colores.
typedef Detail = ({double x, double y, int dx, int dy, int ink});

/// Lado de un punto fino, en píxeles de verdad, si la celda mide [cell]. Siempre entero,
/// para que todos salgan iguales.
int detailDot(int cell) => (cell + 1) ~/ 2;

/// Los cinco colores en RGBA de bytes: en cada entero, el rojo es el byte bajo.
Uint32List paletteInks(ScenePalette p) => Uint32List.fromList([
  for (var i = 0; i < 5; i++)
    0xFF000000 | p.blue(i) << 16 | p.green(i) << 8 | p.red(i),
]);

/// La imagen al doble de tamaño, ya con sus detalles.
Uint32List withDetails(
  Uint32List pixels,
  int width,
  int height,
  List<Detail> details,
  Uint32List inks,
) {
  final w = width * 2, h = height * 2, out = Uint32List(w * h);
  for (var y = 0, p = 0; y < h; y++) {
    final row = (y >> 1) * width;
    for (var x = 0; x < w; x++, p++) {
      out[p] = pixels[row + (x >> 1)];
    }
  }
  for (final d in details) {
    final x = (d.x * 2).round() + d.dx, y = (d.y * 2).round() + d.dy;
    if (x >= 0 && x < w && y >= 0 && y < h) out[y * w + x] = inks[d.ink];
  }
  return out;
}

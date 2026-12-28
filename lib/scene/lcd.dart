import 'dart:math' as math;

/// La pantalla LCD: toda Cala en un solo gris verdoso, entre el de las primeras consolas de
/// bolsillo y el de las siguientes, para descansar la vista. El color no cambia nunca; solo
/// lo claro u oscuro.
///
/// Vale para el programa entero y se lee al arrancar (`LcdStore`). Lo que dibuja en otro
/// isolate tiene que recibirla y ponerla allí.
bool lcd = false;

/// De la tinta a la pantalla, a pasos iguales. Ni negro ni blanco puros: deslumbran menos.
const _ramp = <List<double>>[
  [0x10, 0x15, 0x0f],
  [0x3f, 0x48, 0x34],
  [0x73, 0x7d, 0x5d],
  [0xa7, 0xb1, 0x8a],
  [0xd8, 0xe0, 0xbc],
];

/// Para una imagen ya hecha, como matriz de `ColorFilter`: sin estirar, pero del mismo tono.
List<double> get lcdMatrix => [
  for (var c = 0; c < 3; c++) ...[
    for (final light in const [.299, .587, .114])
      light * (_ramp.last[c] - _ramp.first[c]) / 255,
    0,
    _ramp.first[c],
  ],
  0, 0, 0, 1, 0, //
];

/// Lo claro que es un color, de 0 a 1.
double lightOf(num r, num g, num b) => (r * .299 + g * .587 + b * .114) / 255;

/// El tono que toca a un color, cada componente de 0 a 255. [low] y [high] son lo más oscuro
/// y lo más claro de su paleta: así todas llegan casi de punta a punta y no quedan lavadas.
(double, double, double) lcdTone(
  num r,
  num g,
  num b, {
  double low = 0,
  double high = 1,
}) {
  final from = low * .85;
  final light = ((lightOf(r, g, b) - from) / (high - from)).clamp(0.0, 1.0);
  final double at = math.pow(light, .85) * (_ramp.length - 1.0);
  final i = math.min(at.floor(), _ramp.length - 2);
  double part(int c) =>
      _ramp[i][c] + (_ramp[i + 1][c] - _ramp[i][c]) * (at - i);
  return (part(0), part(1), part(2));
}

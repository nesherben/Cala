import 'dart:math' as math;

import '../tone_buffer.dart';

/// Trazos de cada signo en una caja de 1 de ancho y 1,75 de alto.
typedef _Path = List<(double, double)>;

_Path _arc(
  double cx,
  double cy,
  double rx,
  double ry, [
  double from = 0,
  double to = 360,
]) => [
  for (var i = 0; i <= 28; i++)
    () {
      final a = (from + (to - from) * i / 28) * math.pi / 180;
      return (cx + math.cos(a) * rx, cy + math.sin(a) * ry);
    }(),
];

final Map<String, List<_Path>> _paths = {
  '0': [
    [
      ..._arc(.5, .5, .38, .38, 180, 360),
      ..._arc(.5, 1.25, .38, .38, 0, 180),
      (.12, .5),
    ],
  ],
  '1': [
    [(.2, .42), (.52, .14), (.52, 1.6)],
    [(.16, 1.6), (.88, 1.6)],
  ],
  '2': [
    [..._arc(.5, .5, .37, .38, 190, 385), (.14, 1.6), (.88, 1.6)],
  ],
  '3': [_arc(.47, .48, .36, .36, 200, 445), _arc(.47, 1.23, .4, .4, 275, 510)],
  '4': [
    [(.7, 1.62), (.7, .14), (.1, 1.18), (.92, 1.18)],
  ],
  '5': [
    [(.84, .13), (.2, .13), (.16, .78), ..._arc(.47, 1.16, .4, .46, 235, 505)],
  ],
  '6': [
    _arc(.5, 1.2, .38, .42),
    [(.72, .13), (.34, .56), (.13, 1.1)],
  ],
  '7': [
    [(.12, .13), (.88, .13), (.4, 1.62)],
  ],
  '8': [_arc(.5, .47, .32, .34), _arc(.5, 1.21, .38, .4)],
  '9': [
    _arc(.5, .55, .38, .42),
    [(.28, 1.62), (.66, 1.19), (.87, .65)],
  ],
  '°': [_arc(.32, .34, .2, .21)],
  '-': [
    [(.12, .92), (.62, .92)],
  ],
  'C': [_arc(.52, .87, .4, .74, 48, 312)],
  'F': [
    [(.86, .14), (.16, .14), (.16, 1.62)],
    [(.16, .86), (.7, .86)],
  ],
};

double _widthOf(String c) => switch (c) {
  '°' => .64,
  '-' => .74,
  _ => 1,
};

final _cache = <(String, int), List<String>>{};

/// El signo en filas de `#` y `.`, con [height] filas y las puntas redondas.
List<String> digitBitmap(String c, int height) =>
    _cache.putIfAbsent((c, height), () {
      final u = height / 1.75, radius = math.max(.6, .145 * u);
      final width = (_widthOf(c) * u).ceil();
      bool on(double x, double y) {
        for (final path in _paths[c]!) {
          for (var i = 1; i < path.length; i++) {
            final (ax, ay) = path[i - 1];
            final (bx, by) = path[i];
            final dx = (bx - ax) * u, dy = (by - ay) * u;
            final length = dx * dx + dy * dy;
            final t = length == 0
                ? 0.0
                : (((x - ax * u) * dx + (y - ay * u) * dy) / length).clamp(
                    0.0,
                    1.0,
                  );
            final ex = x - ax * u - dx * t, ey = y - ay * u - dy * t;
            if (ex * ex + ey * ey <= radius * radius) return true;
          }
        }
        return false;
      }

      return [
        for (var y = 0; y < height; y++)
          [for (var x = 0; x < width; x++) on(x + .5, y + .5) ? '#' : '.']
              .join(),
      ];
    });

/// Como [digitBitmap], pero el grado lleva debajo, en pequeño, la letra [unit].
List<String> temperatureBitmap(String c, int height, String unit) {
  final rows = digitBitmap(c, height);
  if (c != '°' || unit.isEmpty) return rows;
  final letter = digitBitmap(unit, math.max(5, (height * .4).round()));
  final width = rows[0].length, top = (height * .52).round();
  final left = (width - letter[0].length) ~/ 2;
  return [
    for (var y = 0; y < height; y++)
      y < top || y >= top + letter.length
          ? rows[y]
          : ('.' * left + letter[y - top]).padRight(width, '.'),
  ];
}

/// Alto de los números para que quepan en [rows] × [columns].
int temperatureSize(int value, {required int rows, required int columns}) {
  final wide = [for (final c in '$value°'.split('')) _widthOf(c) / 1.75 + .07]
      .fold(0.0, (a, b) => a + b);
  return math.min(math.min(rows, 52), columns ~/ wide).clamp(12, 52);
}

/// Última capa: la temperatura, con contorno y sombra. [unit] es «C», «F» o nada.
///
/// Si viene de otra ([from]), los signos que cambian ruedan como un contador:
/// hacia arriba si sube y hacia abajo si baja. [progress] va de 0 a 1.
void paintTemperature(
  ToneBuffer b,
  int temperature, {
  required int top,
  required int left,
  required int size,
  int? from,
  double progress = 1,
  String unit = '',
}) {
  final now = '$temperature°', before = from == null ? now : '$from°';
  final rolls = progress < 1 && before.length == now.length;
  final gap = math.max(1, (size * .07).round());
  final up = temperature >= (from ?? temperature) ? 1 : -1;
  final dots = <(int, int)>[];
  var x = left;
  void glyph(String c, {int shift = 0}) {
    final rows = temperatureBitmap(c, size, unit);
    for (var j = 0; j < rows.length; j++) {
      if (j + shift < 0 || j + shift >= size) continue;
      for (var i = 0; i < rows[j].length; i++) {
        if (rows[j].codeUnitAt(i) != 0x23) continue;
        dots.add((x + i, top + j + shift));
      }
    }
  }

  for (var i = 0; i < now.length; i++) {
    if (rolls && now[i] != before[i]) {
      final way = (size + 3) * up, gone = (way * progress).round();
      glyph(before[i], shift: -gone);
      glyph(now[i], shift: way - gone);
    } else {
      glyph(now[i]);
    }
    x += digitBitmap(now[i], size)[0].length + gap;
  }
  final edge = size >= 36 ? 2 : 1;
  for (final (dx, dy) in dots) {
    b.rect(dx - 1, dy - 1, 2 + edge, 2 + edge, 0);
  }
  for (final (dx, dy) in dots) {
    b.put(dx, dy, 1);
  }
}

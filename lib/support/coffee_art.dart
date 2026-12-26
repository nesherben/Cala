/// Cala dentro de una taza de café. La silueta va en 22×20 puntos y el sombreado, en medios
/// puntos: la luz viene de la izquierda y pasa a la sombra en trama fina, como en las escenas.
library;

import 'dart:math' as math;

const _wide = 22, _high = 20;

/// Lo que mide, en medios puntos.
const coffeeWide = _wide * 2, coffeeHigh = _high * 2;

/// Imágenes de una vuelta entera, que cierra donde empieza.
const coffeeFrames = 48;

/// Lo que dura cada una.
const coffeeStep = Duration(milliseconds: 125);

const _head = [
  '.#.......#.',
  '.##.....##.',
  '.#########.',
  '###########',
  '###########',
  '###########',
  '.#########.',
  '..#######..',
];

/// La taza, desde el borde.
const _cup = [
  '.ccccccccccccsssss....',
  '..ccccccccccsssssss...',
  '..ccccccccccsssss.ss..',
  '..ccccccccccsssss.ss..',
  '..ccccccccccsssssss...',
  '...cccccccccssss......',
  '....cccccccssss.......',
  'cccccccccccccsssssss..',
];
const _rim = 12;

/// Cuánto se ha metido en la taza: se asoma, se esconde despacio y vuelve de un salto.
int _sunk(int f) => switch (f) {
  26 => 2,
  27 => 3,
  28 => 5,
  >= 29 && < 36 => 7,
  36 => 4,
  37 || 38 => 0,
  _ => 1,
};

/// Trama ordenada de 4×4, de 0 a 1.
const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

/// La imagen [frame], fila a fila y en medios puntos: `#` lo más claro, `o` los ojos, `c` a
/// la luz, `s` a la sombra, `k` lo más oscuro y `d` el vaho. La primera vale también quieta.
List<String> coffeeFrame(int frame) {
  final shape = _shape(frame), top = 4 + _sunk(frame % coffeeFrames);
  return [
    for (var y = 0; y < coffeeHigh; y++)
      [
        for (var x = 0; x < coffeeWide; x++)
          _tone(shape[y ~/ 2][x ~/ 2], x, y, top * 2),
      ].join(),
  ];
}

/// De la silueta al color de cada medio punto. [top] es donde empieza la cabeza. La sombra se
/// funde a lo ancho de toda la forma, de un tono al siguiente.
String _tone(String part, int x, int y, int top) {
  final grain = (_bayer[y % 4 * 4 + x % 4] + .5) / 16;
  switch (part) {
    case '#' when y >= _rim * 2:
      // Las patas, por delante y a plena luz.
      return '#';
    case '#':
      // La cabeza es una bola: a la derecha y hacia la barbilla le llega menos luz.
      final u = (x - 18.5) / 11, v = (y - top - 7) / 9;
      return u * .5 + math.max(0, v) * .25 > grain ? 'c' : '#';
    case 'c' || 's':
      // Un cilindro: luz, sombra y el canto derecho, el más oscuro.
      final row = y ~/ 2 - _rim;
      final round = switch (row) {
        // El borde y el plato son planos: la luz les llega más lejos.
        0 => (x - 6) / 34,
        7 => (x - 2) / 40,
        _ => (x - 3) / 31 + (y - _rim * 2) * .012,
      };
      // De 0 a 3, lo más oscuro. El asa sigue la vuelta de la taza.
      final dark = (x >= 36 && row < 7 ? 2.2 + (x - 36) * .08 : round * 2.7)
          .clamp(.0, 2.99);
      final level = dark.floor() + (dark % 1 > grain ? 1 : 0);
      return const ['c', 'c', 's', 'k'][level];
    default:
      return part;
  }
}

/// La silueta de la imagen [frame], fila a fila.
List<String> _shape(int frame) {
  final f = frame % coffeeFrames;
  final rows = [for (var j = 0; j < _high; j++) List.filled(_wide, '.')];
  // El vaho sube serpenteando a los lados de la cabeza y se pierde arriba.
  for (final (x, late) in const [(2, 0), (16, 4)]) {
    for (var i = 0; i < 3; i++) {
      final up = (f + late + i * 2) % 12;
      if (up > 9) continue;
      rows[10 - up][x + ((up ~/ 2).isEven ? 0 : 1)] = 'd';
    }
  }
  final sunk = _sunk(f), top = 4 + sunk;
  final look = f >= 14 && f < 20 ? 1 : 0;
  final blink = f == 7 || f == 8 || f == 41;
  for (var j = 0; j < _head.length && top + j < _rim; j++) {
    for (var i = 0; i < _head[j].length; i++) {
      if (_head[j][i] != '#') continue;
      final eye = j == 4 && !blink && (i == 2 + look || i == 7 + look);
      rows[top + j][4 + i] = eye ? 'o' : '#';
    }
  }
  // Una oreja se le mueve al mirar.
  if (f == 21 || f == 23) rows[top][13] = '.';
  for (var j = 0; j < _cup.length; j++) {
    for (var i = 0; i < _wide; i++) {
      if (_cup[j][i] != '.') rows[_rim + j][i] = _cup[j][i];
    }
  }
  // Las patas, por fuera del borde; escondido, las suelta.
  if (sunk < 4) {
    for (final x in const [5, 6, 12, 13]) {
      rows[_rim][x] = rows[_rim + 1][x] = '#';
    }
  }
  return [for (final r in rows) r.join()];
}

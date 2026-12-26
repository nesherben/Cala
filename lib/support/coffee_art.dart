/// Cala dentro de una taza de café, en 22×20 puntos: `#` el gato, `o` sus ojos, `c` la taza
/// a la luz, `s` a la sombra y `d` el vaho.
library;

const coffeeWide = 22, coffeeHigh = 20;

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

/// La imagen [frame], fila a fila. La primera vale también quieta.
List<String> coffeeFrame(int frame) {
  final f = frame % coffeeFrames;
  final rows = [
    for (var j = 0; j < coffeeHigh; j++) List.filled(coffeeWide, '.'),
  ];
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
    for (var i = 0; i < coffeeWide; i++) {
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

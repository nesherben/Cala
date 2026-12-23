import 'dart:math' as math;

import 'city_time.dart';

/// Responde a «¿va a llover?» en una frase, con los mismos tramos que la trama
/// de las barras. [from] es la primera hora que cuenta: la actual si es hoy.
///
/// Devuelve `null` si faltan horas y no se puede afirmar nada.
String? rainSummary(List<HourSlot> slots, {int from = 0, bool today = false}) {
  bool wet(int i) => slots[i].point?.sky.isWet ?? false;
  final last = slots.length - 1;
  var a = from;
  while (a <= last && !wet(a)) {
    a++;
  }
  if (a > last) return _dry(slots.skip(from));

  var b = a;
  while (b < last && wet(b + 1)) {
    b++;
  }
  final spell = [for (var i = a; i <= b; i++) slots[i].point!];
  final sky = spell
      .map((p) => p.sky)
      .reduce((x, y) => x.index > y.index ? x : y);
  final chances = [for (final p in spell) ?p.rainProbability];
  final unsure = chances.isNotEmpty && chances.reduce(math.max) < 50;
  final name = unsure ? 'Posible ${sky.label.toLowerCase()}' : sky.label;

  final fromStart = a == from, toEnd = b == last;
  final start = slots[a].hour, end = toEnd ? 0 : slots[b + 1].hour;
  final when = switch ((fromStart, toEnd)) {
    (true, true) => today ? 'el resto del día' : 'todo el día',
    (true, false) => 'hasta ${_at(end)}',
    (false, true) => 'desde ${_at(start)}',
    (false, false) => 'de $start a $end',
  };
  var more = false;
  for (var i = b + 1; i <= last; i++) {
    more |= wet(i);
  }
  return '$name $when${more ? ' y más tarde' : ''}';
}

String? _dry(Iterable<HourSlot> slots) {
  if (slots.any((s) => s.point == null)) return null;
  final top = slots
      .map((s) => s.point!.rainProbability ?? 0)
      .fold(0.0, math.max);
  return top >= 30
      ? 'Podría llover (hasta ${top.round()} %)'
      : 'Sin lluvia prevista';
}

String _at(int hour) => hour == 1 ? 'la 1' : 'las $hour';

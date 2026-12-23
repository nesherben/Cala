import 'dart:math' as math;

import 'city_time.dart';
import 'forecast.dart';

/// Responde a «¿va a llover?» en una frase, con los mismos tramos que la trama
/// de las barras. [from] es la primera hora que cuenta: la actual si es hoy.
///
/// Devuelve `null` si faltan horas y no se puede afirmar nada.
String? rainSummary(List<HourSlot> slots, {int from = 0, bool today = false}) {
  final spells = <_Spell>[];
  for (var i = from; i < slots.length; i++) {
    if (!(slots[i].point?.sky.isWet ?? false)) continue;
    if (spells.isNotEmpty && spells.last.end == i - 1) {
      spells.last.end = i;
    } else {
      spells.add(_Spell(slots, i));
    }
  }
  if (spells.isEmpty) return _dry(slots.skip(from));

  // El primero que parece seguro; una llovizna dudosa no debe tapar la tormenta
  // de la tarde.
  final sure = spells.indexWhere((s) => !s.unsure);
  final n = math.max(0, sure), spell = spells[n];
  final a = spell.start, b = spell.end, last = slots.length - 1;
  final sky = spell.points
      .map((p) => p.sky)
      .reduce((x, y) => x.index > y.index ? x : y);
  final name = spell.unsure ? 'Posible ${sky.label.toLowerCase()}' : sky.label;

  final start = slots[a].hour;
  final end = b == last ? 0 : slots[b + 1].hour;
  // Si faltan las horas siguientes, no se sabe cuándo para.
  final open = b < last && slots[b + 1].point == null;
  final when = switch ((a == from, b == last)) {
    _ when open => 'desde ${_at(start)}',
    (true, true) => today ? 'el resto del día' : 'todo el día',
    (true, false) => 'hasta ${_at(end)}',
    (false, true) => 'desde ${_at(start)}',
    // La hora que se repite al atrasar el reloj.
    _ when start == end => 'hacia ${_at(start)}',
    _ => 'de $start a $end',
  };
  final before = n > 0, after = n < spells.length - 1;
  return '$name $when'
      '${before ? ' y quizá antes' : ''}${after ? ' y más tarde' : ''}';
}

class _Spell {
  _Spell(this._slots, this.start) : end = start;

  final List<HourSlot> _slots;
  final int start;
  int end;

  Iterable<HourPoint> get points =>
      _slots.getRange(start, end + 1).map((s) => s.point!);

  bool get unsure {
    final chances = [for (final p in points) ?p.rainProbability];
    return chances.isNotEmpty && chances.reduce(math.max) < 50;
  }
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

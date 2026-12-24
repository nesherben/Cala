import 'dart:math' as math;

import '../core/strings.dart';
import 'city_time.dart';
import 'forecast.dart';

/// Responde a «¿va a llover?» en una frase, con los mismos tramos que la trama
/// de las barras. [from] es la primera hora que cuenta: la actual si es hoy.
///
/// Con [past] cuenta lo que hubo, sin probabilidades.
///
/// Devuelve `null` si faltan horas y no se puede afirmar nada.
String? rainSummary(
  List<HourSlot> slots, {
  int from = 0,
  bool today = false,
  bool past = false,
}) {
  final spells = <_Spell>[];
  for (var i = from; i < slots.length; i++) {
    if (!(slots[i].point?.sky.isWet ?? false)) continue;
    if (spells.isNotEmpty && spells.last.end == i - 1) {
      spells.last.end = i;
    } else {
      spells.add(_Spell(slots, i, past));
    }
  }
  if (spells.isEmpty) return _dry(slots.skip(from), past);

  // El primero que parece seguro; una llovizna dudosa no debe tapar la tormenta
  // de la tarde.
  final sure = spells.indexWhere((s) => !s.unsure);
  final n = math.max(0, sure), spell = spells[n];
  final a = spell.start, b = spell.end, last = slots.length - 1;
  final sky = spell.points
      .map((p) => p.sky)
      .reduce((x, y) => x.index > y.index ? x : y);
  final name = spell.unsure ? tr.possible(sky.label) : sky.label;

  final start = slots[a].hour;
  final end = b == last ? 0 : slots[b + 1].hour;
  // Si faltan las horas siguientes, no se sabe cuándo para.
  final open = b < last && slots[b + 1].point == null;
  final when = switch ((a == from, b == last)) {
    _ when open => tr.since(start),
    (true, true) => today ? tr.restOfDay : tr.allDay,
    (true, false) => tr.until(end),
    (false, true) => tr.since(start),
    // La hora que se repite al atrasar el reloj.
    _ when start == end => tr.around(start),
    _ => tr.between(start, end),
  };
  final before = n > 0, after = n < spells.length - 1;
  // Lo que venga después puede no ser seguro.
  final doubtful = !spell.unsure && spells.skip(n + 1).every((s) => s.unsure);
  return '$name $when'
      '${before ? tr.maybeBefore : ''}${after ? (doubtful ? tr.maybeLater : tr.againLater) : ''}';
}

class _Spell {
  _Spell(this._slots, this.start, this._past) : end = start;

  final List<HourSlot> _slots;
  final int start;
  final bool _past;
  int end;

  Iterable<HourPoint> get points =>
      _slots.getRange(start, end + 1).map((s) => s.point!);

  bool get unsure {
    if (_past) return false;
    final chances = [for (final p in points) ?p.rainProbability];
    return chances.isNotEmpty && chances.reduce(math.max) < 50;
  }
}

String? _dry(Iterable<HourSlot> slots, bool past) {
  if (slots.any((s) => s.point == null)) return null;
  if (past) return tr.dryDay;
  final top = slots
      .map((s) => s.point!.rainProbability ?? 0)
      .fold(0.0, math.max);
  return top >= 30 ? tr.mightRain(top.round()) : tr.noRain;
}

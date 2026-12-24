import 'dart:math' as math;

import '../core/strings.dart';
import 'city_time.dart';
import 'forecast.dart';
import 'sky_kind.dart';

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

  // Todos los tramos con sus horas. Si son muchos, de la primera a la última.
  final showers = spells.length > _most;
  final shown = showers ? [_joined(spells)] : spells;
  final text = StringBuffer();
  String? named;
  for (final (i, spell) in shown.indexed) {
    final name = spell.unsure ? tr.possible(spell.sky.label) : spell.sky.label;
    if (i > 0) text.write(i == shown.length - 1 ? tr.and : ', ');
    // El nombre solo se repite si cambia.
    if (name != named) text.write('${i == 0 ? name : name.toLowerCase()} ');
    named = name;
    if (showers) text.write('${tr.onAndOff} ');
    text.write(_when(slots, spell, from, today));
  }
  // Lo distinto, con sus horas: «…, con tormenta de 12 a 14».
  final others = <SkyKind, List<_Spell>>{};
  for (final spell in shown) {
    for (final run in spell.others) {
      others.putIfAbsent(run.sky, () => []).add(run);
    }
  }
  for (final MapEntry(key: sky, value: runs) in others.entries) {
    final label = runs.every((r) => r.unsure)
        ? tr.possible(sky.label)
        : sky.label;
    final hours = runs.length > _most
        ? tr.atTimes
        : runs.map((r) => _when(slots, r, from, today)).join(tr.and);
    text.write('${tr.along} ${label.toLowerCase()} $hours');
  }
  return '$text';
}

/// Con más tramos la frase se haría ilegible.
const _most = 2;

String _when(List<HourSlot> slots, _Spell spell, int from, bool today) {
  final a = spell.start, b = spell.end, last = slots.length - 1;
  final start = slots[a].hour;
  final end = b == last ? 0 : slots[b + 1].hour;
  // Si faltan las horas siguientes, no se sabe cuándo para.
  final open = b < last && slots[b + 1].point == null;
  return switch ((a == from, b == last)) {
    _ when open => tr.since(start),
    (true, true) => today ? tr.restOfDay : tr.allDay,
    (true, false) => tr.until(end),
    (false, true) => tr.since(start),
    // La hora que se repite al atrasar el reloj.
    _ when start == end => tr.around(start),
    _ => tr.between(start, end),
  };
}

/// Todos en uno. Es seguro si lo es alguno.
_Spell _joined(List<_Spell> spells) =>
    _Spell(spells.first._slots, spells.first.start, spells.first._past)
      ..end = spells.last.end;

class _Spell {
  _Spell(this._slots, this.start, this._past) : end = start;

  final List<HourSlot> _slots;
  final int start;
  final bool _past;
  int end;

  Iterable<HourPoint> get points =>
      _slots.getRange(start, end + 1).map((s) => s.point).nonNulls;

  /// Lo que más dura de lo que moja; si empatan, lo más suave.
  SkyKind get sky {
    final hours = <SkyKind, int>{};
    for (final p in points.where((p) => p.sky.isWet)) {
      hours.update(p.sky, (n) => n + 1, ifAbsent: () => 1);
    }
    return hours.keys.reduce((x, y) {
      final more = hours[x]!.compareTo(hours[y]!);
      return more > 0 || more == 0 && x.index < y.index ? x : y;
    });
  }

  /// Los ratos en que cae otra cosa. En una tormenta, que llueva se da por hecho.
  List<_Spell> get others {
    final main = sky, runs = <_Spell>[];
    for (var i = start; i <= end; i++) {
      final now = _slots[i].point?.sky;
      if (now == null || !now.isWet || now == main) continue;
      if (main == SkyKind.storm && now == SkyKind.rain) continue;
      if (runs.isNotEmpty && runs.last.end == i - 1 && runs.last.sky == now) {
        runs.last.end = i;
      } else {
        runs.add(_Spell(_slots, i, _past));
      }
    }
    return runs;
  }

  bool get unsure {
    if (_past) return false;
    final chances = [
      for (final p in points)
        if (p.sky.isWet) ?p.rainProbability,
    ];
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

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/diary.dart';
import '../../domain/forecast.dart';
import '../home/home_controller.dart';
import '../providers.dart';

final diaryProvider = NotifierProvider<DiaryController, List<DiaryDay>?>(
  DiaryController.new,
);

/// Los días apuntados, del más antiguo al más nuevo; `null` mientras se leen.
class DiaryController extends Notifier<List<DiaryDay>?> {
  late Future<void> _ready;

  DateTime get _now => ref.read(clockProvider)();
  DateTime get today => dayOf(_now);

  @override
  List<DiaryDay>? build() {
    _ready = _load();
    return null;
  }

  Future<void> _load() async {
    final store = ref.read(diaryStoreProvider);
    await store.prepare();
    List<DiaryDay> days;
    try {
      days = await store.read();
    } catch (_) {
      days = const [];
    }
    if (ref.mounted) state = days;
  }

  /// Vuelve a leerlo: con la app detrás, el widget ha podido marcar hoy.
  Future<void> refresh() async {
    await _ready;
    if (!ref.mounted) return;
    final before = state;
    final List<DiaryDay> days;
    try {
      days = await ref.read(diaryStoreProvider).read();
    } catch (_) {
      return;
    }
    // Si entretanto se ha apuntado algo aquí, manda eso.
    if (!ref.mounted || !identical(state, before)) return;
    if (jsonEncode(days) != jsonEncode(before)) state = days;
  }

  /// Marca hoy, con el tiempo de ahora. `false` si no se ha podido guardar.
  Future<bool> mark(Mood mood) async {
    await _ready;
    if (!ref.mounted) return false;
    final now = _now, local = now.toLocal(), date = dayOf(now);
    final forecast = await _forecast();
    if (!ref.mounted) return false;
    final old = state?.where((d) => d.date == date).firstOrNull;
    return _put(
      DiaryDay(
        date: date,
        minute: local.hour * 60 + local.minute,
        mood: mood,
        note: old?.note ?? '',
        weather: forecast == null ? null : weatherAt(forecast, now),
      ),
    );
  }

  /// La línea de un día ya marcado.
  Future<bool> write(DateTime date, String note) async {
    await _ready;
    if (!ref.mounted) return false;
    final day = state?.where((d) => d.date == date).firstOrNull;
    if (day == null || day.note == note.trim()) return true;
    return _put(day.withNote(note.trim()));
  }

  Future<bool> _put(DiaryDay day) async {
    final before = state;
    state = [
      for (final d in before ?? const <DiaryDay>[])
        if (d.date != day.date) d,
      day,
    ]..sort((a, b) => a.date.compareTo(b.date));
    try {
      await ref.read(diaryStoreProvider).put(day);
      return true;
    } catch (_) {
      // Sin espacio: no se enseña como guardado lo que no lo está.
      if (ref.mounted) state = before;
      return false;
    }
  }

  /// Los días de una copia que aquí no están. Lanza un error si no se han podido guardar.
  Future<void> add(List<DiaryDay> others) async {
    await _ready;
    final all = await ref.read(diaryStoreProvider).add(others);
    if (ref.mounted) state = all;
  }

  /// Cuando ya se han leído.
  Future<List<DiaryDay>> read() async {
    await _ready;
    return state ?? const [];
  }

  Future<bool> clear() async {
    await _ready;
    if (!ref.mounted) return false;
    try {
      await ref.read(diaryStoreProvider).clear();
    } catch (_) {
      return false;
    }
    if (ref.mounted) state = const [];
    return true;
  }

  /// La del lugar del móvil si está en la lista: mirar otra ciudad no cambia el tiempo
  /// que se ha tenido. Sin red, vale la guardada.
  Future<Forecast?> _forecast() async {
    try {
      final home = ref.read(homeProvider);
      final here = home.places.where((p) => p.isHere).firstOrNull;
      if (home.forecast != null && (here == null || home.place!.isHere)) {
        return home.forecast;
      }
      final repository = ref.read(repositoryProvider);
      if (here != null) return await repository.saved(here);
      // Recién abierta, la pantalla puede no haber leído aún nada.
      final stored = await ref.read(placeStoreProvider).read();
      if (stored == null) return null;
      final place =
          stored.all.where((p) => p.isHere).firstOrNull ??
          stored.all[stored.active];
      return await repository.saved(place) ??
          (await repository.load(place)).forecast;
    } catch (_) {
      return null;
    }
  }
}

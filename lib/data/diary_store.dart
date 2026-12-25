import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../domain/diary.dart';
import '../scene/bitmaps.dart';

/// El diario, en un archivo de este móvil que también lee su widget.
class DiaryStore {
  DiaryStore(this._folder);

  static const _platform = MethodChannel('cala/platform');

  final Future<Directory> Function() _folder;
  Future<void> _queue = Future.value();

  Future<File> _file(String name) async =>
      File('${(await _folder()).path}/$name');

  /// Del más antiguo al más nuevo.
  Future<List<DiaryDay>> read() async {
    await _queue;
    return _read();
  }

  Future<List<DiaryDay>> _read() async {
    final file = await _file('journal.json');
    if (!await file.exists()) return [];
    final text = await file.readAsString();
    try {
      final days = <DiaryDay>[];
      for (final j in (jsonDecode(text) as Map)['days'] as List) {
        try {
          days.add(DiaryDay.fromJson(j as Map<String, dynamic>));
        } catch (_) {
          // Un día dañado no se lleva a los demás.
        }
      }
      return days..sort((a, b) => a.date.compareTo(b.date));
    } catch (_) {
      // Son apuntes de una persona: lo que no se entiende se aparta, no se pisa.
      await file.rename('${file.path}.bad');
      return [];
    }
  }

  static final _moods = [
    for (final m in Mood.values)
      {'name': m.name, 'color': m.color, 'ink': m.ink, 'face': moodBitmaps[m]},
  ];

  /// Deja el archivo listo para el widget, y quita los paisajes automáticos de la
  /// 1.10.0, que no eran apuntes.
  Future<void> prepare() => _then(() async {
    final old = await _file('diary.json');
    if (await old.exists()) await old.delete();
    final file = await _file('journal.json');
    // También si lo escribió una versión con otras caras o colores: el widget los lee de ahí.
    if (!await file.exists() ||
        !(await file.readAsString()).contains(jsonEncode(_moods))) {
      await _write(await _read());
    }
  }).catchError((_) {});

  /// Apunta el día, o lo cambia si ya estaba. Lanza un error si no se ha podido guardar.
  Future<void> put(DiaryDay day) => _then(() async {
    final days = await _read();
    await _write([
      for (final d in days)
        if (d.date != day.date) d,
      day,
    ]);
  });

  /// Añade los días que faltan, sin tocar los que ya están. Devuelve cómo queda.
  Future<List<DiaryDay>> add(List<DiaryDay> others) async {
    late List<DiaryDay> all;
    await _then(() async => _write(all = joinDays(await _read(), others)));
    return all;
  }

  Future<void> clear() => _then(() => _write([]));

  Future<void> _write(List<DiaryDay> days) async {
    final file = await _file('journal.json'), draft = File('${file.path}.tmp');
    await draft.writeAsString(
      jsonEncode({
        'days': [for (final d in days) d.toJson()],
        // Los dibujos y colores, para no repetirlos en el lado nativo.
        'moods': _moods,
        'icons': {
          for (final e in skyBitmaps.entries) e.key.name: e.value,
          'moon': moonBitmap,
        },
      }),
      flush: true,
    );
    await draft.rename(file.path);
    try {
      await _platform.invokeMethod<void>('updateWidget');
    } catch (_) {
      // Sin widgets, o en una prueba.
    }
  }

  /// En fila. Un fallo lo recibe quien lo pidió, y no para a los siguientes.
  Future<void> _then(Future<void> Function() job) {
    final done = _queue.then((_) => job());
    _queue = done.catchError((_) {});
    return done;
  }
}

/// Lo que se ha tocado en el widget del diario para abrir la app.
class DiaryLink {
  static const _platform = MethodChannel('cala/platform');

  /// `null` si no se ha abierto desde ahí. Solo contesta una vez.
  Future<({Mood? mood})?> take() async {
    try {
      final name = await _platform.invokeMethod<String>('diaryTouch');
      return name == null ? null : (mood: Mood.values.asNameMap()[name]);
    } catch (_) {
      return null;
    }
  }
}

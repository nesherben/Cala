import 'dart:convert';
import 'dart:io';

import '../domain/diary.dart';

/// El diario, en un archivo de este móvil. Un archivo dañado empieza de cero.
class DiaryStore {
  DiaryStore(this._folder);

  /// Algo más de un año.
  static const maxDays = 400;

  final Future<Directory> Function() _folder;
  Future<void> _queue = Future.value();

  Future<File> get _file async => File('${(await _folder()).path}/diary.json');

  /// Del más antiguo al más nuevo.
  Future<List<DiaryDay>> read() async {
    await _queue;
    return _read();
  }

  Future<List<DiaryDay>> _read() async {
    try {
      final list = jsonDecode(await (await _file).readAsString()) as List;
      final days = <DiaryDay>[];
      for (final j in list) {
        try {
          days.add(DiaryDay.fromJson(j as Map<String, dynamic>));
        } catch (_) {
          // Un día dañado no se lleva a los demás.
        }
      }
      return days;
    } catch (_) {
      return [];
    }
  }

  /// Hoy se apunta de nuevo cada vez; de los pasados, solo los que faltan.
  Future<void> add(({DiaryDay? today, List<DiaryDay> past}) seen) =>
      _then(() async {
        final days = {for (final d in await _read()) d.date: d};
        for (final d in seen.past) {
          days.putIfAbsent(d.date, () => d);
        }
        if (seen.today case final d?) days[d.date] = d;
        final all = days.values.toList()
          ..sort((a, b) => a.date.compareTo(b.date));
        final kept = all.skip(all.length > maxDays ? all.length - maxDays : 0);
        final file = await _file, draft = File('${file.path}.tmp');
        await draft.writeAsString(
          jsonEncode([for (final d in kept) d.toJson()]),
          flush: true,
        );
        await draft.rename(file.path);
      });

  Future<void> clear() => _then(() async {
    final file = await _file;
    if (await file.exists()) await file.delete();
  });

  /// En fila, y sin fallar hacia fuera: el diario es un extra.
  Future<void> _then(Future<void> Function() job) =>
      _queue = _queue.then((_) => job()).catchError((_) {});
}

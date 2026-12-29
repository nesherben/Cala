import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/drive_backup.dart';
import '../../domain/backup.dart';
import '../../domain/diary.dart';
import '../diary/diary_controller.dart';
import '../providers.dart';

/// [note] es `null` sin conectar. [missing] son los días de la copia que no están en el
/// móvil, si se sabe; [restored], los que acaban de volver.
typedef BackupState = ({
  BackupNote? note,
  BackupJob? job,
  BackupProblem? problem,
  int missing,
  int? restored,
});

final backupProvider = NotifierProvider<BackupController, BackupState>(
  BackupController.new,
);

/// El diario en Drive. Guardar suma y restaurar añade: nunca se pierde un día.
class BackupController extends Notifier<BackupState> {
  /// Para no subir la línea del día palabra a palabra.
  static const _calm = Duration(seconds: 8);

  Timer? _timer;
  late Future<void> _ready;

  /// Cambia con cada cambio del diario: dice si lo subido ya es viejo.
  int _edits = 0;

  DriveBackup? get _drive => ref.read(driveBackupProvider);

  @override
  BackupState build() {
    ref.onDispose(() => _timer?.cancel());
    if (_drive != null) {
      ref.listen(diaryProvider, (before, now) {
        // De `null` a algo es que se acaba de leer.
        if (before != null && now != null) unawaited(_changed());
      });
    }
    _ready = _load();
    return (note: null, job: null, problem: null, missing: 0, restored: null);
  }

  Future<void> _load() async {
    if (_drive == null) return;
    // Tras construirse, que es cuando se puede cambiar el estado.
    final note = await ref.read(backupStoreProvider).read();
    if (ref.mounted) _set(note: note);
  }

  void _set({
    BackupNote? note,
    BackupJob? job,
    BackupProblem? problem,
    int? missing,
    int? restored,
  }) => state = (
    note: note ?? state.note,
    job: job,
    problem: problem,
    missing: missing ?? state.missing,
    restored: restored,
  );

  Future<void> _keep(BackupNote? note) async {
    try {
      await ref.read(backupStoreProvider).write(note);
    } catch (_) {
      // Sin espacio: vale hasta cerrar la aplicación.
    }
  }

  Future<void> _changed() async {
    _edits++;
    await _ready;
    final note = state.note;
    if (!ref.mounted || note == null) return;
    if (!note.pending) {
      final next = _with(note, pending: true);
      state = (
        note: next,
        job: state.job,
        problem: state.problem,
        missing: state.missing,
        restored: state.restored,
      );
      await _keep(next);
    }
    if (!ref.mounted) return;
    _timer?.cancel();
    if (note.auto) _timer = Timer(_calm, () => unawaited(catchUp()));
  }

  static BackupNote _with(BackupNote n, {bool? auto, bool? pending}) => (
    auto: auto ?? n.auto,
    pending: pending ?? n.pending,
    id: n.id,
    saved: n.saved,
    days: n.days,
  );

  /// Copia lo que quede pendiente, sin abrir ninguna ventana.
  Future<void> catchUp() async {
    await _ready;
    if (!ref.mounted) return;
    final note = state.note;
    if (note == null || !note.auto) return;
    final days = await ref.read(diaryProvider.notifier).read();
    // El diario vacío no se sube: la copia se queda como está.
    if (!ref.mounted || days.isEmpty) return;
    if (!note.pending && !_markedAfter(days.last, note.saved)) return;
    if (state.job != null) return;
    await _run(BackupJob.save, () => _save(ask: false));
  }

  /// El widget marca hoy con la app cerrada, sin que nadie anote que falta copiarlo.
  static bool _markedAfter(DiaryDay day, DateTime? saved) {
    if (saved == null) return false;
    final d = day.date;
    // Solo se sabe el minuto: hasta que acaba.
    return DateTime(d.year, d.month, d.day, 0, day.minute + 1).isAfter(saved);
  }

  Future<void> connect() => _run(BackupJob.connect, () async {
    final BackupCopy? copy;
    try {
      copy = await _drive!.read(ask: true, choose: true);
    } on BackupException catch (e) {
      // Conectada, pero con una copia que no se entiende: así se puede borrar.
      if (e.id == null || !ref.mounted) rethrow;
      final note = (auto: true, pending: true, id: e.id, saved: null, days: 0);
      _set(note: note, job: BackupJob.connect);
      await _keep(note);
      rethrow;
    }
    if (!ref.mounted) return;
    final days = await ref.read(diaryProvider.notifier).read();
    if (!ref.mounted) return;
    final note = (
      auto: true,
      pending: days.isNotEmpty,
      id: copy?.id,
      saved: copy?.saved,
      days: copy?.days.length ?? 0,
    );
    _set(note: note, job: BackupJob.connect, missing: _missing(copy, days));
    await _keep(note);
    if (days.isNotEmpty && ref.mounted) await _save(ask: true);
  });

  Future<void> save() => _run(BackupJob.save, () => _save(ask: true));

  Future<void> _save({required bool ask}) async {
    final edits = _edits, known = state.note!.id;
    final copy = await _drive!.read(ask: ask);
    if (!ref.mounted) return;
    // Sin nadie delante no se empieza otra copia: podría ser otra cuenta, o que se haya
    // borrado a propósito desde otro móvil.
    if (!ask && known != null && copy?.id != known) {
      throw const BackupException(BackupProblem.gone);
    }
    final days = await ref.read(diaryProvider.notifier).read();
    if (!ref.mounted) return;
    final saved = await _drive!.write(
      joinDays(days, copy?.days ?? const []),
      id: copy?.id,
      ask: ask,
    );
    if (!ref.mounted) return;
    final late = edits != _edits;
    final note = (
      auto: state.note!.auto,
      pending: late,
      id: saved.id,
      saved: saved.saved,
      days: saved.days.length,
    );
    _set(note: note, job: state.job, missing: _missing(saved, days));
    await _keep(note);
    if (late && note.auto && ref.mounted) {
      _timer?.cancel();
      _timer = Timer(_calm, () => unawaited(catchUp()));
    }
  }

  /// Añade al diario los días de la copia que no están en el móvil.
  Future<void> restore() async {
    int? back;
    await _run(BackupJob.restore, () async {
      final copy = await _drive!.read(ask: true);
      if (!ref.mounted) return;
      if (copy == null) throw const BackupException(BackupProblem.gone);
      final diary = ref.read(diaryProvider.notifier);
      final missing = _missing(copy, await diary.read());
      try {
        if (missing > 0) await diary.add(copy.days);
      } catch (_) {
        throw const BackupException(BackupProblem.notSaved);
      }
      if (!ref.mounted) return;
      back = missing;
      _set(job: BackupJob.restore, missing: 0);
    });
    if (ref.mounted && back != null) _set(restored: back);
  }

  /// Borra la copia de Drive y apaga la automática, que la volvería a crear.
  Future<void> delete() => _run(BackupJob.delete, () async {
    final copy = state.note!.id;
    if (copy != null) await _drive!.delete(copy);
    if (!ref.mounted) return;
    _timer?.cancel();
    const note = (auto: false, pending: true, id: null, saved: null, days: 0);
    _set(note: note, job: BackupJob.delete, missing: 0);
    await _keep(note);
  });

  Future<void> toggleAuto() async {
    final note = state.note;
    if (note == null || state.job != null) return;
    final next = _with(note, auto: !note.auto);
    _timer?.cancel();
    _set(note: next);
    await _keep(next);
    if (ref.mounted) await catchUp();
  }

  /// Este móvil deja de copiar. La copia sigue en Drive.
  Future<void> disconnect() async {
    if (state.job != null) return;
    _timer?.cancel();
    state = (note: null, job: null, problem: null, missing: 0, restored: null);
    await _keep(null);
  }

  static int _missing(BackupCopy? copy, List<DiaryDay> days) {
    final here = {for (final d in days) d.date};
    return copy?.days.where((d) => !here.contains(d.date)).length ?? 0;
  }

  /// De una en una: mientras hay algo en marcha, los botones no hacen nada.
  Future<void> _run(BackupJob job, Future<void> Function() work) async {
    await _ready;
    if (!ref.mounted || state.job != null || _drive == null) return;
    _timer?.cancel();
    _set(job: job);
    BackupProblem? problem;
    try {
      await work();
    } on BackupException catch (e) {
      problem = e.problem;
    } catch (_) {
      problem = BackupProblem.failed;
    }
    if (ref.mounted) _set(problem: problem);
  }
}

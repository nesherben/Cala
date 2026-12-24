import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/updater.dart';
import '../providers.dart';

enum UpdatePhase {
  none,
  checking,
  unknown,
  available,
  downloading,

  /// Detenida hasta que vuelva la conexión.
  waiting,
  ready,
  failed,
}

/// [version] es la nueva; [installed], la que hay.
typedef UpdateState = ({
  UpdatePhase phase,
  String version,
  String installed,
  double? progress,
  bool hidden,
});

final updateProvider = NotifierProvider<UpdateController, UpdateState>(
  UpdateController.new,
);

/// Busca al abrir la aplicación y, si sigue abierta, cada seis horas al volver a ella.
/// Nada se descarga ni se instala sin pedirlo.
class UpdateController extends Notifier<UpdateState> {
  static const _every = Duration(hours: 6);

  Timer? _poll;
  Release? _release;
  DateTime? _checked;

  Updater? get _updater => ref.read(updaterProvider);

  @override
  UpdateState build() {
    ref.onDispose(() => _poll?.cancel());
    if (_updater != null) unawaited(Future.microtask(_start));
    return (
      phase: UpdatePhase.none,
      version: '',
      installed: '',
      progress: null,
      hidden: false,
    );
  }

  void _set(
    UpdatePhase phase, {
    String? version,
    String? installed,
    double? progress,
    bool? hidden,
  }) {
    if (!ref.mounted) return;
    state = (
      phase: phase,
      version: version ?? state.version,
      installed: installed ?? state.installed,
      progress: progress,
      hidden: hidden ?? state.hidden,
    );
  }

  /// Recupera una descarga a medias; si es de la versión instalada, la borra.
  Future<void> _start() async {
    try {
      final installed = await _updater!.installed();
      _set(UpdatePhase.none, installed: installed);
      final going = await _updater!.status();
      if (!ref.mounted) return;
      if (going != null) {
        if (Updater.isNewer(going.version, installed)) {
          await _follow();
          if (state.phase != UpdatePhase.failed) return;
        }
        await _updater!.clear();
      }
    } catch (_) {
      // Sin ese dato no se puede comparar: se intentará al volver.
    }
    await check();
  }

  /// Con [byHand] se enseña también lo que se había apartado con «Ahora no».
  Future<void> check({bool byHand = false}) async {
    final updater = _updater;
    if (updater == null || !ref.mounted) return;
    if (const {
      UpdatePhase.checking,
      UpdatePhase.downloading,
      UpdatePhase.waiting,
      UpdatePhase.ready,
    }.contains(state.phase)) {
      if (byHand) _set(state.phase, progress: state.progress, hidden: false);
      return;
    }
    final now = ref.read(clockProvider)(), last = _checked;
    if (!byHand && last != null && now.difference(last).abs() < _every) return;
    _checked = now;
    _set(UpdatePhase.checking);
    try {
      final installed = await updater.installed();
      final release = _release = await updater.latest();
      final newer =
          release != null && Updater.isNewer(release.version, installed);
      _set(
        newer ? UpdatePhase.available : UpdatePhase.none,
        version: newer ? release.version : '',
        installed: installed,
        hidden: byHand ? false : null,
      );
    } catch (_) {
      // Sin conexión no es un problema de Cala: solo se cuenta si se ha pedido.
      _checked = null;
      _set(UpdatePhase.unknown);
    }
  }

  void hide() => _set(state.phase, progress: state.progress, hidden: true);

  Future<void> download() async {
    final updater = _updater, release = _release;
    if (updater == null) return;
    if (release == null) return check(byHand: true);
    _set(UpdatePhase.downloading, version: release.version);
    try {
      await updater.start(release);
      await _follow();
    } catch (_) {
      _set(UpdatePhase.failed);
    }
  }

  /// Para la descarga y borra lo que se hubiera bajado.
  Future<void> cancel() async {
    _poll?.cancel();
    try {
      await _updater?.clear();
    } catch (_) {
      return _set(UpdatePhase.failed);
    }
    if (!ref.mounted) return;
    _poll?.cancel();
    if (_release != null) return _set(UpdatePhase.available);
    // Venía de otra vez que se abrió la aplicación: hay que volver a buscarla.
    _set(UpdatePhase.none);
    await check(byHand: true);
  }

  Future<void> _follow() async {
    _poll?.cancel();
    Download? d;
    try {
      d = await _updater!.status();
    } catch (_) {
      _set(UpdatePhase.failed);
      return;
    }
    if (!ref.mounted) return;
    switch (d?.state) {
      case null:
        // Cancelada desde la notificación.
        _set(_release == null ? UpdatePhase.none : UpdatePhase.available);
      case 'ready':
        _set(UpdatePhase.ready, version: d!.version);
      case 'failed':
        _set(UpdatePhase.failed, version: d!.version);
      default:
        _set(
          d!.state == 'waiting' ? UpdatePhase.waiting : UpdatePhase.downloading,
          version: d.version,
          progress: d.progress,
        );
        _poll = Timer(const Duration(seconds: 1), _follow);
    }
  }

  Future<void> install() async {
    try {
      await _updater?.install();
    } catch (_) {
      _set(UpdatePhase.failed);
    }
  }
}

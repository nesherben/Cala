import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/sound_mix.dart';

/// Pide al lado nativo (`Ambience.kt`) los sonidos de la cala. Nunca falla hacia
/// fuera: el sonido es un extra.
class SoundPlayer {
  static const _platform = MethodChannel('cala/sound');

  /// Sin nada pedido aún, para que lo primero se mande siempre.
  Map<SoundLayer, double>? _mix;
  bool _lent = false;

  /// Cambia poco a poco a estas capas; vacío, se calla.
  void play(Map<SoundLayer, double> mix) {
    if (mapEquals(mix, _mix)) return;
    _mix = mix;
    if (!_lent) _send(mix);
  }

  /// Enseña el volumen multimedia del móvil, el que manda aquí.
  void showVolume() => _call('showVolume');

  /// El modo de pruebas lo usa mientras está abierto; al cerrarse vuelve lo de antes.
  void lend(bool lent) {
    _lent = lent;
    _send(lent ? const {} : _mix ?? const {});
  }

  void _send(Map<SoundLayer, double> mix) =>
      _call('mix', {for (final e in mix.entries) e.key.name: e.value});

  void _call(String method, [Object? arguments]) => unawaited(
    _platform.invokeMethod<void>(method, arguments).catchError((_) {}),
  );
}

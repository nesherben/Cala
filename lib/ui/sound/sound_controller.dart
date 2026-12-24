import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';

/// Si el sonido está encendido.
final soundProvider = NotifierProvider<SoundController, bool>(
  SoundController.new,
);

class SoundController extends Notifier<bool> {
  bool _chosen = false;

  @override
  bool build() {
    unawaited(_load());
    return false;
  }

  Future<void> _load() async {
    final saved = await ref.read(soundStoreProvider).read();
    if (ref.mounted && !_chosen) state = saved;
  }

  void toggle() {
    _chosen = true;
    state = !state;
    // Que se vea qué volumen manda, sobre todo si está a cero.
    if (state) ref.read(soundPlayerProvider).showVolume();
    unawaited(_save(state));
  }

  Future<void> _save(bool on) async {
    try {
      await ref.read(soundStoreProvider).write(on);
    } catch (_) {
      // Sin espacio: vale hasta cerrar la aplicación.
    }
  }
}

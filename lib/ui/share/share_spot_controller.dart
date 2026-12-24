import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';

/// Si la imagen dice la ciudad donde está el móvil.
final shareSpotProvider = NotifierProvider<ShareSpotController, bool>(
  ShareSpotController.new,
);

class ShareSpotController extends Notifier<bool> {
  bool _chosen = false;

  @override
  bool build() {
    unawaited(_load());
    return false;
  }

  Future<void> _load() async {
    final saved = await ref.read(shareStoreProvider).read();
    if (ref.mounted && !_chosen) state = saved;
  }

  void toggle() {
    _chosen = true;
    state = !state;
    unawaited(_save(state));
  }

  Future<void> _save(bool on) async {
    try {
      await ref.read(shareStoreProvider).write(on);
    } catch (_) {
      // Sin espacio: vale hasta cerrar la aplicación.
    }
  }
}

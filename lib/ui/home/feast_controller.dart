import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/feast.dart';
import '../../scene/scene_params.dart';
import '../providers.dart';
import '../units/units_controller.dart';
import 'home_controller.dart';
import 'landscape_controller.dart';

/// Si la cala se adorna en las fiestas y con las estaciones.
final festiveProvider = NotifierProvider<FestiveController, bool>(
  FestiveController.new,
);

class FestiveController extends Notifier<bool> {
  /// Cuando ya se ha leído lo guardado.
  late Future<void> ready;
  bool _chosen = false;

  @override
  bool build() {
    ready = _load();
    return true;
  }

  Future<void> _load() async {
    final saved = await ref.read(festiveStoreProvider).read();
    if (ref.mounted && !_chosen) state = saved;
  }

  void toggle() {
    _chosen = true;
    state = !state;
    unawaited(_save(state));
  }

  Future<void> _save(bool on) async {
    try {
      await ref.read(festiveStoreProvider).write(on);
    } catch (_) {
      // Sin espacio: vale hasta cerrar la aplicación.
    }
  }
}

/// La que se elige a mano en el modo tester.
final forcedFeastProvider = Provider<FeastDay?>((_) => null);

/// Lo que se celebra el día que se mira, en la ciudad que se mira.
final feastProvider = Provider<FeastDay?>((ref) {
  if (!ref.watch(festiveProvider)) return null;
  return ref.watch(forcedFeastProvider) ??
      ref.watch(homeProvider.select((s) => s.view))?.feast;
});

/// La escena de la hora que se mira; `null` sin previsión.
final sceneProvider = Provider<SceneParams?>(
  (ref) => ref
      .watch(homeProvider.select((s) => s.view))
      ?.scene(
        ref.watch(unitsProvider),
        feast: ref.watch(feastProvider),
        land: ref.watch(landscapeProvider),
      ),
);

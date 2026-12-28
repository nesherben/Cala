import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/landscape.dart';
import '../providers.dart';
import 'home_controller.dart';
import 'towns_controller.dart';

/// Qué paisaje se quiere ver.
final landscapeChoiceProvider =
    NotifierProvider<LandscapeController, LandscapeChoice>(
      LandscapeController.new,
    );

class LandscapeController extends Notifier<LandscapeChoice> {
  /// Cuando ya se ha leído lo guardado.
  late Future<void> ready;
  bool _chosen = false;

  @override
  LandscapeChoice build() {
    ready = _load();
    return LandscapeChoice.auto;
  }

  Future<void> _load() async {
    final saved = await ref.read(landscapeStoreProvider).read();
    if (ref.mounted && !_chosen) state = saved;
  }

  void choose(LandscapeChoice choice) {
    _chosen = true;
    state = choice;
    unawaited(_save(choice));
  }

  Future<void> _save(LandscapeChoice choice) async {
    try {
      await ref.read(landscapeStoreProvider).write(choice);
    } catch (_) {
      // Sin espacio: vale hasta cerrar la aplicación.
    }
  }
}

/// El que se elige a mano en el modo tester.
final forcedLandscapeProvider = Provider<Landscape?>((_) => null);

/// El del día y la ciudad que se miran.
final landscapeProvider = Provider<Landscape>((ref) {
  final choice = ref.watch(landscapeChoiceProvider);
  ref.watch(townsProvider);
  final view = ref.watch(homeProvider.select((s) => s.view));
  return ref.watch(forcedLandscapeProvider) ??
      (view == null
          ? Landscape.cove
          : landscapeOf(view.forecast, choice, view.day.date));
});

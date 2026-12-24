import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';

/// Si se avisa de la lluvia, y si Android no ha dejado encenderlo.
typedef RainAlertsState = ({bool on, bool denied});

final rainAlertsOnProvider =
    NotifierProvider<RainAlertsController, RainAlertsState>(
      RainAlertsController.new,
    );

class RainAlertsController extends Notifier<RainAlertsState> {
  bool _busy = false;

  @override
  RainAlertsState build() {
    unawaited(refresh());
    return (on: false, denied: false);
  }

  /// También al volver de los ajustes del móvil: allí se puede quitar el permiso.
  Future<void> refresh() async {
    if (_busy) return;
    final on = await ref.read(rainAlertsProvider).isOn();
    if (ref.mounted && !_busy) state = (on: on, denied: !on && state.denied);
  }

  Future<void> toggle() async {
    if (_busy) return;
    _busy = true;
    final want = !state.on;
    final on = await ref.read(rainAlertsProvider).set(want);
    _busy = false;
    if (ref.mounted) state = (on: on, denied: want && !on);
  }
}

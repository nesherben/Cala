import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';

/// Si está encendido, y si Android no ha dejado encenderlo.
typedef NotifyState = ({bool on, bool denied});

final rainAlertsOnProvider = NotifierProvider<NotifyController, NotifyState>(
  RainAlertsController.new,
);

final weatherNoticeOnProvider = NotifierProvider<NotifyController, NotifyState>(
  WeatherNoticeController.new,
);

class RainAlertsController extends NotifyController {
  @override
  Future<bool> isOn() => ref.read(rainAlertsProvider).isOn();
  @override
  Future<bool> set(bool on) => ref.read(rainAlertsProvider).set(on);
}

class WeatherNoticeController extends NotifyController {
  @override
  Future<bool> isOn() => ref.read(weatherNoticeProvider).isOn();
  @override
  Future<bool> set(bool on) => ref.read(weatherNoticeProvider).set(on);
}

/// Lo que necesita permiso para notificar.
abstract class NotifyController extends Notifier<NotifyState> {
  Future<bool> isOn();
  Future<bool> set(bool on);

  bool _busy = false;

  @override
  NotifyState build() {
    unawaited(refresh());
    return (on: false, denied: false);
  }

  /// También al volver de los ajustes del móvil: allí se puede quitar el permiso.
  Future<void> refresh() async {
    if (_busy) return;
    final on = await isOn();
    if (ref.mounted && !_busy) state = (on: on, denied: !on && state.denied);
  }

  Future<void> toggle() async {
    if (_busy) return;
    _busy = true;
    final want = !state.on;
    final on = await set(want);
    _busy = false;
    if (ref.mounted) state = (on: on, denied: want && !on);
  }
}

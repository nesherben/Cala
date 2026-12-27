import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/battery.dart';
import '../providers.dart';

/// Si está encendido, y si Android no ha dejado encenderlo.
typedef NotifyState = ({bool on, bool denied});

final rainAlertsOnProvider = NotifierProvider<NotifyController, NotifyState>(
  RainAlertsController.new,
);

final weatherNoticeOnProvider = NotifierProvider<NotifyController, NotifyState>(
  WeatherNoticeController.new,
);

final newsAlertsOnProvider = NotifierProvider<NotifyController, NotifyState>(
  NewsAlertsController.new,
);

/// Si el ahorro de batería estorba. Se vuelve a mirar al volver a la aplicación.
final batteryStateProvider = NotifierProvider<BatteryController, BatteryState>(
  BatteryController.new,
);

class BatteryController extends Notifier<BatteryState> {
  @override
  BatteryState build() {
    unawaited(refresh());
    return (held: false, saving: false);
  }

  Future<void> refresh() async {
    final now = await ref.read(batteryProvider).read();
    if (ref.mounted) state = now;
  }
}

class RainAlertsController extends NotifyController {
  @override
  Future<bool> isOn() => ref.read(rainAlertsProvider).isOn();
  @override
  Future<bool> set(bool on) => ref.read(rainAlertsProvider).set(on);
}

class NewsAlertsController extends NotifyController {
  @override
  Future<bool> isOn() => ref.read(weatherAlertsProvider).isOn();
  @override
  Future<bool> set(bool on) => ref.read(weatherAlertsProvider).set(on);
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

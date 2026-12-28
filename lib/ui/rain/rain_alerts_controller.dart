import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/battery.dart';
import '../../domain/alert_plan.dart';
import '../providers.dart';

/// Si está encendido, y si Android no ha dejado encenderlo.
typedef NotifyState = ({bool on, bool denied});

final weatherNoticeOnProvider = NotifierProvider<NotifyController, NotifyState>(
  WeatherNoticeController.new,
);

final weatherAlertsOnProvider = NotifierProvider<NotifyController, NotifyState>(
  WeatherAlertsController.new,
);

/// «Seguir mi ubicación». Quien la enciende tiene que haberla explicado antes.
final followHereProvider = NotifierProvider<NotifyController, NotifyState>(
  FollowHereController.new,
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

/// El horario y los avisos de más.
final alertPlanProvider = NotifierProvider<AlertPlanController, AlertPlan>(
  AlertPlanController.new,
);

class AlertPlanController extends Notifier<AlertPlan> {
  bool _touched = false;

  @override
  AlertPlan build() {
    unawaited(_load());
    return usualPlan;
  }

  Future<void> _load() async {
    final saved = await ref.read(weatherAlertsProvider).plan();
    // Lo que se acaba de tocar manda sobre lo guardado.
    if (ref.mounted && !_touched) state = saved;
  }

  Future<void> change({int? from, int? to, bool? daily, bool? air}) {
    _touched = true;
    state = (
      from: from ?? state.from,
      to: to ?? state.to,
      daily: daily ?? state.daily,
      air: air ?? state.air,
    );
    return ref.read(weatherAlertsProvider).setPlan(state);
  }
}

class WeatherAlertsController extends NotifyController {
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

class FollowHereController extends NotifyController {
  @override
  Future<bool> isOn() => ref.read(locationProvider).follows();
  @override
  Future<bool> set(bool on) => ref.read(locationProvider).setFollows(on);
}

/// Lo que necesita un permiso para encenderse.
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

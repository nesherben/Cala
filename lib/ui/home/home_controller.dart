import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/weather_failure.dart';
import '../../data/weather_repository.dart';
import '../../domain/place.dart';
import '../providers.dart';
import '../spanish.dart';
import 'home_state.dart';

final homeProvider = NotifierProvider<HomeController, HomeState>(
  HomeController.new,
);

class HomeController extends Notifier<HomeState> {
  static const playStep = Duration(milliseconds: 650);

  Timer? _player, _minute;
  ({Place place, Future<String?> done})? _refreshing;

  /// Cambia con cada elección de ciudad: manda la última.
  int _choice = 0;

  /// Mientras no se elija otra hora, la pantalla sigue al reloj.
  bool _followNow = true;

  DateTime get _now => ref.read(clockProvider)();
  WeatherRepository get _repository => ref.read(repositoryProvider);

  @override
  HomeState build() {
    ref.onDispose(() {
      _player?.cancel();
      _minute?.cancel();
    });
    _minute = Timer.periodic(const Duration(minutes: 1), (_) => _tick());
    unawaited(Future.microtask(_start));
    return const HomeState(starting: true);
  }

  Future<void> _start() async {
    final place = await ref.read(placeStoreProvider).read();
    if (!ref.mounted) return;
    if (place == null) {
      state = const HomeState();
      return;
    }
    final saved = await _repository.saved(place);
    if (!ref.mounted) return;
    state = HomeState(
      place: place,
      forecast: saved,
      view: saved == null ? null : ForecastView.of(saved, _now),
      loading: true,
    );
    await refresh();
  }

  /// Pide datos si los guardados han caducado. Devuelve el aviso para quien lo
  /// haya pedido con el dedo.
  Future<String?> refresh() async {
    final place = state.place;
    if (place == null) return null;
    final going = _refreshing;
    if (going != null && identical(going.place, place)) return going.done;
    final done = _refresh(place);
    _refreshing = (place: place, done: done);
    try {
      return await done;
    } finally {
      if (identical(_refreshing?.done, done)) _refreshing = null;
    }
  }

  Future<String?> _refresh(Place place) async {
    state = state.copy(loading: true);
    WeatherFailure? failure;
    try {
      final r = await _repository.load(place);
      // Entretanto se ha podido elegir otra ciudad.
      if (!ref.mounted || !identical(state.place, place)) return null;
      _show(place, r);
      failure = state.failure;
      if (failure == null) {
        return 'Actualizado a ${whenFetched(r.forecast.fetchedAt, _now)}';
      }
    } on WeatherFailure catch (e) {
      failure = e;
    } catch (_) {
      // Nada debe dejar la pantalla cargando para siempre.
      failure = WeatherFailure.service;
    }
    if (!ref.mounted || !identical(state.place, place)) return null;
    state = HomeState(
      place: place,
      forecast: state.forecast,
      view: state.view,
      failure: failure,
      playing: state.playing,
    );
    return '${failure.message}.';
  }

  void _show(Place place, WeatherLoad r) {
    final old = _followNow ? null : state.view;
    final view = ForecastView.of(
      r.forecast,
      _now,
      date: old?.day.date,
      slotIndex: old?.slotIndex,
    );
    state = HomeState(
      place: place,
      forecast: r.forecast,
      view: view,
      failure: r.failure ?? (view == null ? WeatherFailure.service : null),
      playing: state.playing && view != null,
    );
    unawaited(ref.read(widgetPublisherProvider).publish(r.forecast));
  }

  /// Cambia de ciudad. Lanza [WeatherFailure] y deja todo como estaba si no se
  /// puede cargar.
  Future<void> choose(Place place) async {
    final choice = ++_choice;
    final r = await _repository.load(place);
    if (!ref.mounted || choice != _choice) return;
    _stop();
    _followNow = true;
    // La zona horaria buena es la que devuelve el servicio.
    final exact = place.withTimezone(r.forecast.place.timezone);
    await ref.read(placeStoreProvider).write(exact);
    if (!ref.mounted) return;
    _show(exact, r);
  }

  void _tick() {
    final v = state.view, forecast = state.forecast;
    if (forecast == null) return;
    final next = _followNow || v == null
        ? ForecastView.of(forecast, _now)
        : ForecastView.of(
            forecast,
            _now,
            date: v.day.date,
            slotIndex: v.slotIndex,
          );
    if (next == null) return;
    // Si no había vista, el fallo era que aún no había llegado ese día.
    state = v == null
        ? HomeState(place: state.place, forecast: forecast, view: next)
        : state.copy(view: next);
  }

  /// Al volver a la aplicación.
  void resume() {
    if (state.starting || state.place == null) return;
    _tick();
    unawaited(refresh());
  }

  /// Al dejar de verse.
  void pause() {
    if (state.playing) {
      _stop();
      state = state.copy(playing: false);
    }
  }

  void selectSlot(int i) => _select(slotIndex: i);

  void selectDay(int i) {
    final v = state.view;
    if (v == null) return;
    final date = v.days[i].date;
    _select(date: date, slotIndex: v.sameHour(date));
  }

  void _select({DateTime? date, required int slotIndex}) {
    final v = state.view;
    if (v == null) return;
    _stop();
    final next = ForecastView.of(
      v.forecast,
      _now,
      date: date ?? v.day.date,
      slotIndex: slotIndex,
    );
    _followNow = next?.isNow ?? true;
    state = state.copy(view: next, playing: false);
  }

  void goToNow() {
    final v = state.view;
    if (v == null) return;
    _stop();
    _followNow = true;
    state = state.copy(view: ForecastView.of(v.forecast, _now), playing: false);
  }

  void togglePlay() {
    if (state.playing) {
      _stop();
      state = state.copy(playing: false);
      return;
    }
    _select(slotIndex: 0);
    if (state.view == null) return;
    _followNow = false;
    state = state.copy(playing: true);
    _player = Timer.periodic(playStep, (_) {
      final v = state.view;
      if (v == null || v.slotIndex >= v.slots.length - 1) {
        _stop();
        state = state.copy(playing: false);
        return;
      }
      state = state.copy(
        view: ForecastView.of(
          v.forecast,
          _now,
          date: v.day.date,
          slotIndex: v.slotIndex + 1,
        ),
      );
    });
  }

  void _stop() {
    _player?.cancel();
    _player = null;
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/weather_failure.dart';
import '../../data/place_store.dart';
import '../../data/weather_repository.dart';
import '../../data/widget_cities.dart';
import '../../domain/forecast.dart';
import '../../domain/place.dart';
import '../dates.dart';
import '../providers.dart';
import '../units/units_controller.dart';
import 'feast_controller.dart';
import 'home_state.dart';
import 'landscape_controller.dart';
import 'lcd_controller.dart';
import 'towns_controller.dart';

final homeProvider = NotifierProvider<HomeController, HomeState>(
  HomeController.new,
);

/// No caben más ciudades. No se ha pedido nada a la red.
class PlacesFull implements Exception {
  const PlacesFull();
}

class HomeController extends Notifier<HomeState> {
  static const maxPlaces = 5;
  static const playStep = Duration(milliseconds: 650);

  /// Cuánto se espera sin tocar la pantalla para volver a la hora actual.
  static const returnAfter = Duration(seconds: 3);

  Timer? _player, _minute, _return;

  /// Si se ha movido la hora con el dedo, y si el dedo sigue puesto.
  bool _moved = false, _held = false;
  ({Place place, Future<String?> done})? _refreshing;

  /// Cambia con cada elección de ciudad: manda la última.
  int _choice = 0;

  /// La que se está abriendo.
  Place? _opening;

  /// Cuándo se miró por última vez dónde está el móvil.
  DateTime? _located;
  static const _followEvery = Duration(minutes: 5);

  /// Mientras no se elija otra hora, la pantalla sigue al reloj.
  bool _followNow = true;

  DateTime get _now => ref.read(clockProvider)();
  WeatherRepository get _repository => ref.read(repositoryProvider);
  WidgetCities get _widgets => ref.read(widgetCitiesProvider);

  @override
  HomeState build() {
    ref.onDispose(() {
      _player?.cancel();
      _minute?.cancel();
      _return?.cancel();
    });
    // Con otras unidades, el widget se dibuja de nuevo.
    ref.listen(unitsProvider, (_, _) {
      if (state.forecast case final f?) _publish(f);
    });
    ref.listen(landscapeChoiceProvider, (_, _) {
      if (state.forecast case final f?) _publish(f);
    });
    ref.listen(townsProvider, (_, _) async {
      await ref.read(townsProvider.notifier).saved;
      if (!ref.mounted) return;
      if (state.forecast case final f?) _publish(f);
    });
    ref.listen(lcdProvider, (_, _) async {
      // Antes: al acabar los widgets se avisa también al fondo.
      await ref.read(lcdProvider.notifier).repaint();
      if (!ref.mounted) return;
      if (state.forecast case final f?) _publish(f);
    });
    ref.listen(festiveProvider, (_, _) {
      if (state.forecast case final f?) _publish(f);
    });
    _minute = Timer.periodic(const Duration(minutes: 1), (_) => _tick());
    unawaited(Future.microtask(_start));
    return const HomeState(starting: true);
  }

  void _publish(Forecast forecast) {
    final units = ref.read(unitsProvider), festive = ref.read(festiveProvider);
    final landscape = ref.read(landscapeChoiceProvider);
    unawaited(
      ref
          .read(widgetPublisherProvider)
          .publish(forecast, units, festive: festive, landscape: landscape),
    );
    unawaited(
      _widgets.update(
        state.places,
        forecast,
        units,
        festive: festive,
        landscape: landscape,
      ),
    );
  }

  /// Un widget tiene otra ciudad: sus imágenes, sin esperar a que se cierre la aplicación.
  Future<void> widgetsChanged() async {
    await _widgets.preview(
      state.places,
      ref.read(unitsProvider),
      festive: ref.read(festiveProvider),
      landscape: ref.read(landscapeChoiceProvider),
    );
    if (!ref.mounted) return;
    if (state.forecast case final f?) _publish(f);
  }

  Future<void> _start() async {
    await ref.read(unitsProvider.notifier).ready;
    await ref.read(festiveProvider.notifier).ready;
    await ref.read(landscapeChoiceProvider.notifier).ready;
    final stored = await ref.read(placeStoreProvider).read();
    // Con el guardado roto se ha podido elegir ciudad entretanto.
    if (!ref.mounted || state.place != null) return;
    if (stored == null) {
      state = const HomeState();
      return;
    }
    final touched = _placeOf(await _widgets.touched(), stored.all);
    if (!ref.mounted || state.place != null) return;
    final place = touched ?? stored.all[stored.active];
    unawaited(_repository.keepOnly(stored.all));
    unawaited(_widgets.save(stored.all));
    unawaited(ref.read(imageSharerProvider).clean());
    final saved = await _repository.saved(place);
    if (!ref.mounted) return;
    state = HomeState(
      places: stored.all,
      place: place,
      forecast: saved,
      view: saved == null ? null : ForecastView.of(saved, _now),
      loading: true,
    );
    if (touched != null) _save();
    await refresh();
  }

  static Place? _placeOf(String? id, List<Place> places) =>
      places.where((p) => WidgetCities.idOf(p) == id).firstOrNull;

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
      unawaited(_followHere(place));
    }
  }

  /// Con la ubicación del móvil a la vista, mira si se ha movido y va detrás. No
  /// pide el permiso: si ya no lo hay, sigue la última conocida.
  Future<void> _followHere(Place place) async {
    if (!ref.mounted || !place.isHere || !identical(state.place, place)) return;
    final now = _now, last = _located;
    if (last != null && now.difference(last).abs() < _followEvery) return;
    _located = now;
    final here = await ref.read(locationProvider).current();
    if (here == null || !ref.mounted || _opening != null) return;
    if (!identical(state.place, place)) return;
    if (here.kmTo(place) < 2) {
      // Sin moverse apenas se puede haber pasado a la ciudad de al lado.
      if (ref.read(locationProvider).precise) await _nameHere(place, at: here);
      return;
    }
    try {
      await choose(here);
    } catch (_) {
      // Sin red: sigue la anterior, con su nombre, hasta la próxima vez.
      _located = null;
    }
  }

  Future<String?> _refresh(Place place) async {
    state = state.copy(loading: true);
    WeatherFailure? failure;
    try {
      final r = await _repository.load(place);
      // Entretanto se ha podido elegir otra ciudad.
      if (!ref.mounted) return null;
      if (!identical(state.place, place)) {
        // Puede ser una ciudad ya quitada, que acaba de volver a guardarse.
        unawaited(tidy());
        return null;
      }
      _show(place, r);
      _publish(r.forecast);
      unawaited(_nameHere(place));
      failure = state.failure;
      if (failure == null) {
        return updatedText(r.forecast.fetchedAt, _now);
      }
    } on WeatherFailure catch (e) {
      failure = e;
    } catch (_) {
      // Nada debe dejar la pantalla cargando para siempre.
      failure = WeatherFailure.service;
    }
    if (!ref.mounted || !identical(state.place, place)) return null;
    state = HomeState(
      places: state.places,
      place: place,
      forecast: state.forecast,
      view: state.view,
      failure: failure,
      playing: state.playing,
    );
    return '${failure.message}.';
  }

  /// Si el día elegido acaba de quedar atrás, vuelve a la hora actual. Uno pasado se
  /// ha elegido a propósito: se queda.
  void _leavePast() {
    final v = state.view;
    if (v == null || v.isPast || !v.day.date.isBefore(v.city.dateOf(_now))) {
      return;
    }
    _stop();
    _followNow = true;
    state = state.copy(playing: false);
  }

  void _show(Place place, WeatherLoad r, {List<Place>? places}) {
    _leavePast();
    final old = _followNow ? null : state.view;
    final view = ForecastView.of(
      r.forecast,
      _now,
      date: old?.day.date,
      slotIndex: old?.slotIndex,
    );
    state = HomeState(
      places: places ?? state.places,
      place: place,
      forecast: r.forecast,
      view: view,
      failure: r.failure ?? (view == null ? WeatherFailure.service : null),
      playing: state.playing && view != null,
    );
  }

  bool _canAdd({required bool here}) =>
      state.places.length < maxPlaces ||
      here && state.places.any((p) => p.isHere);

  /// La ubicación nueva sustituye a la anterior, así que con ella siempre cabe.
  bool get canAddHere => _canAdd(here: true);

  /// Cambia de ciudad y la guarda si es nueva. Lanza [PlacesFull] o
  /// [WeatherFailure] y deja todo como estaba si no se puede.
  Future<void> choose(Place asked) async {
    final choice = ++_choice;
    if (asked.isHere) _located = _now;
    try {
      await _choose(asked, choice);
    } finally {
      if (choice == _choice) _opening = null;
    }
  }

  Future<void> _choose(Place asked, int choice) async {
    final known = state.places.where((p) => p.isSame(asked)).firstOrNull;
    if (known == null && !_canAdd(here: asked.isHere)) throw const PlacesFull();

    _opening = known ?? asked;
    // Una ciudad guardada se abre con lo que haya, sin esperar a la red.
    if (known != null) {
      final saved = await _repository.saved(known);
      if (!ref.mounted || choice != _choice) return;
      if (saved != null && ForecastView.of(saved, _now) != null) {
        _open(known, (forecast: saved, failure: null, downloaded: false));
        _publish(saved);
        unawaited(refresh());
        // Recién ubicado en el mismo sitio: el nombre de antes pudo salir mal.
        if (asked.isHere &&
            !identical(asked, known) &&
            ref.read(locationProvider).precise) {
          unawaited(_nameHere(state.place!, at: asked));
        }
        return;
      }
    }
    final place = known ?? asked;
    final r = await _repository.load(place);
    if (!ref.mounted || choice != _choice) return;
    if (ForecastView.of(r.forecast, _now) == null) {
      // Lo guardado ya no llega a hoy.
      throw r.failure ?? WeatherFailure.service;
    }
    if (known == null && !_canAdd(here: asked.isHere)) throw const PlacesFull();
    // La zona horaria buena es la que devuelve el servicio.
    _open(place.withTimezone(r.forecast.place.timezone), r);
    _publish(r.forecast);
    unawaited(tidy());
    unawaited(_nameHere(state.place!));
  }

  /// Averigua en qué pueblo o ciudad está la ubicación del móvil. Llega después
  /// que el tiempo, para no hacerlo esperar; si falla, se repite al actualizar.
  ///
  /// Con [at], dónde está ahora mismo, lo vuelve a preguntar aunque ya lo sepa.
  Future<void> _nameHere(Place place, {Place? at}) async {
    if (!place.isHere || at == null && place.spot != null) return;
    final spot = await ref.read(locationProvider).nameOf(at ?? place);
    if (spot == null || spot == place.spot || !ref.mounted) return;
    // Cambiar el lugar a media descarga haría que se descartara.
    if (_refreshing case final going? when identical(going.place, place)) {
      await going.done;
      if (!ref.mounted) return;
    }
    final i = state.places.indexWhere((p) => identical(p, place));
    if (i < 0) return;
    final named = place.withSpot(spot);
    final places = [...state.places]..[i] = named;
    final forecast = state.forecast;
    if (identical(state.place, place) && forecast != null) {
      final now = forecast.named(named);
      _show(named, (
        forecast: now,
        failure: state.failure,
        downloaded: false,
      ), places: places);
      _publish(now);
      // Con el nombre ya se puede saber cuánta gente vive ahí.
      if (!(now.site?.peopleAsked ?? false)) unawaited(refresh());
    } else if (!identical(state.place, place)) {
      state = state.copy(places: places);
    }
    _save();
  }

  void _open(Place place, WeatherLoad r) {
    _stop();
    _followNow = true;
    final places = [...state.places];
    var i = places.indexWhere((p) => p.isSame(place));
    if (i < 0 && place.isHere) i = places.indexWhere((p) => p.isHere);
    if (i < 0) {
      places.add(place);
    } else {
      places[i] = place;
    }
    _show(place, r, places: places);
    _save();
  }

  /// Quita una ciudad que no sea la que se ve. Devuelve su posición, para
  /// poder deshacerlo, o `null` si no se puede.
  int? remove(Place place) {
    final i = state.places.indexWhere((p) => identical(p, place));
    if (i < 0 || identical(place, state.place)) return null;
    // Si se estaba cargando, ya no interesa. Otra que se esté cargando, sí.
    if (identical(place, _opening)) _choice++;
    state = state.copy(places: [...state.places]..removeAt(i));
    _save();
    return i;
  }

  void restore(Place place, int index) {
    if (state.places.length >= maxPlaces) return;
    state = state.copy(
      places: [...state.places]
        ..insert(index.clamp(0, state.places.length), place),
    );
    _save();
  }

  /// Borra las previsiones de las ciudades que ya no están.
  Future<void> tidy() => _repository.keepOnly(state.places);

  Future<void> _writes = Future.value();

  /// En fila: la última lista es la que queda.
  void _save() {
    final places = (
      all: state.places,
      active: state.places.indexWhere((p) => identical(p, state.place)),
    );
    final store = ref.read(placeStoreProvider);
    unawaited(_widgets.save(places.all));
    _writes = _writes.then((_) => store.write(places)).catchError((_) {
      // Sin espacio: la lista vale mientras la aplicación siga abierta.
    });
  }

  void _tick() {
    _leavePast();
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
        ? HomeState(
            places: state.places,
            place: state.place,
            forecast: forecast,
            view: next,
          )
        : state.copy(view: next);
  }

  /// Con la app detrás, «Seguir mi ubicación» ha podido cambiar el sitio guardado: vale ese,
  /// y no el de antes, que volvería a los widgets.
  Future<void> _adoptHere() async {
    if (!state.places.any((p) => p.isHere)) return;
    await _writes;
    final SavedPlaces? stored;
    try {
      stored = await ref.read(placeStoreProvider).read();
    } catch (_) {
      return;
    }
    if (!ref.mounted) return;
    final i = state.places.indexWhere((p) => p.isHere);
    final here = stored?.all.where((p) => p.isHere).firstOrNull;
    if (i < 0 || here == null) return;
    final old = state.places[i];
    if (old.isSameSpot(here) && old.spot == here.spot) return;
    final places = [...state.places]..[i] = here;
    if (!identical(state.place, old)) {
      state = state.copy(places: places);
      return;
    }
    final saved = await _repository.saved(here);
    if (saved == null || !ref.mounted || !identical(state.place, old)) return;
    _show(here, (
      forecast: saved,
      failure: null,
      downloaded: false,
    ), places: places);
  }

  /// Al volver a la aplicación.
  Future<void> resume() async {
    if (state.starting || state.place == null) return;
    await _adoptHere();
    if (!ref.mounted) return;
    _tick();
    // Desde un widget con su propia ciudad se abre esa.
    final touched = _placeOf(await _widgets.touched(), state.places);
    if (!ref.mounted) return;
    if (touched == null || identical(touched, state.place)) {
      await refresh();
      return;
    }
    try {
      await choose(touched);
    } catch (_) {
      // Sin red y sin nada guardado: sigue la que estaba.
    }
  }

  /// Al dejar de verse.
  void pause() {
    if (state.playing) {
      _stop();
      state = state.copy(playing: false);
    }
  }

  void selectSlot(int i) => _select(slotIndex: i);

  /// Como [selectSlot], pero de paso: al rato vuelve a la hora actual.
  void peekSlot(int i) {
    _select(slotIndex: i);
    final v = state.view;
    // En otro día no: se ha elegido a propósito.
    _moved = v != null && v.isToday && !v.isNow;
    _waitToReturn();
  }

  /// El dedo toca la pantalla o se levanta, en cualquier sitio.
  void touch({required bool down}) {
    _held = down;
    _waitToReturn();
  }

  void _waitToReturn() {
    _return?.cancel();
    if (_moved && !_held) _return = Timer(returnAfter, goToNow);
  }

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
    _return?.cancel();
    _moved = false;
  }
}

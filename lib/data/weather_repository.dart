import 'dart:io';

import '../core/weather_failure.dart';
import '../domain/air.dart';
import '../domain/forecast.dart';
import '../domain/place.dart';
import 'air_quality_api.dart';
import 'met_norway_api.dart';
import 'open_meteo_api.dart';
import 'weather_cache.dart';

/// [failure] acompaña a unos datos guardados que no se han podido renovar.
typedef WeatherLoad = ({
  Forecast forecast,
  WeatherFailure? failure,
  bool downloaded,
});

class WeatherRepository {
  WeatherRepository({
    required this._openMeteo,
    required this._metNorway,
    required this._cache,
    required this._clock,
    this._air,
  });

  static const limitPause = Duration(hours: 1);

  final OpenMeteoApi _openMeteo;
  final MetNorwayApi _metNorway;
  final WeatherCache _cache;
  final AirQualityApi? _air;
  final DateTime Function() _clock;
  DateTime? _pausedUntil;

  /// Lo guardado para ese lugar, aunque haya caducado.
  Future<Forecast?> saved(Place place) async =>
      (await _cache.read(place))?.named(place);

  /// Olvida la previsión de los demás lugares.
  Future<void> keepOnly(List<Place> places) => _cache.keepOnly(places);

  /// Lanza [WeatherFailure] solo si no hay ni datos nuevos ni guardados.
  Future<WeatherLoad> load(Place place) async {
    final now = _clock();
    final old = await saved(place);
    // Si alguien retrasa el reloj del móvil, lo guardado parecería eterno.
    if (old != null &&
        now.isBefore(old.expiresAt) &&
        !now.isBefore(old.fetchedAt)) {
      return (forecast: old, failure: null, downloaded: false);
    }
    // A la vez que el tiempo, y sin poder estropearlo.
    final air = _air?.fetch(place) ?? Future.value(const {});
    Future<WeatherLoad> store(Forecast f) async =>
        _store(f.withAir(_orOld(await air, old)));
    WeatherFailure failure;
    try {
      return await store(await _fromOpenMeteo(place, now));
    } on WeatherFailure catch (e) {
      failure = e;
    }
    if (_metNorway.isEnabled) {
      try {
        return await store(await _metNorway.fetch(place, now, old));
      } on WeatherFailure {
        // Se cuenta el fallo del servicio principal.
      }
    }
    if (old == null) throw failure;
    return (forecast: old, failure: failure, downloaded: false);
  }

  /// Sin aire nuevo valen las horas que ya se sabían.
  static Map<DateTime, AirPoint> _orOld(
    Map<DateTime, AirPoint> air,
    Forecast? old,
  ) => air.isNotEmpty || old == null || !old.hasAir
      ? air
      : {
          for (final h in old.hours)
            h.timeUtc: AirPoint(
              aqi: h.aqi,
              pollen: h.pollen,
              pollenKind: h.pollenKind,
            ),
        };

  Future<Forecast> _fromOpenMeteo(Place place, DateTime now) async {
    final pause = _pausedUntil ??= await _cache.readPause();
    // Una pausa más larga que la nuestra viene de un reloj cambiado.
    if (pause != null &&
        now.isBefore(pause) &&
        pause.difference(now) <= limitPause) {
      throw WeatherFailure.limited;
    }
    try {
      return await _openMeteo.fetch(place, now);
    } on WeatherFailure catch (e) {
      if (e == WeatherFailure.limited) {
        final until = _pausedUntil = now.add(limitPause);
        await _cache.writePause(until);
      }
      rethrow;
    }
  }

  Future<WeatherLoad> _store(Forecast f) async {
    try {
      await _cache.write(f);
    } on FileSystemException {
      // Sin espacio: los datos valen igual, solo que no quedan guardados.
    }
    return (forecast: f, failure: null, downloaded: true);
  }
}

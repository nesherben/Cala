import 'dart:io';

import '../core/weather_failure.dart';
import '../domain/air.dart';
import '../domain/forecast.dart';
import '../domain/place.dart';
import '../domain/sea.dart';
import 'air_quality_api.dart';
import 'climate_api.dart';
import 'geocoding_api.dart';
import 'marine_api.dart';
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
    this._sea,
    this._cities,
    this._climate,
  });

  static const limitPause = Duration(hours: 1);

  final OpenMeteoApi _openMeteo;
  final MetNorwayApi _metNorway;
  final WeatherCache _cache;
  final AirQualityApi? _air;
  final MarineApi? _sea;
  final GeocodingApi? _cities;
  final ClimateApi? _climate;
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
    // Y lo de una versión anterior puede venir sin los días pasados.
    if (old != null &&
        old.pastAsked &&
        now.isBefore(old.expiresAt) &&
        !now.isBefore(old.fetchedAt)) {
      // Puede venir sin aire o sin mar: de una versión anterior, o porque tardaron.
      final asked = old.hasAir ? null : _air?.fetch(place);
      final sea = old.seaAsked ? null : _sea?.fetch(place);
      final about = _siteOf(place, old);
      final air = await asked ?? const {}, water = await sea;
      final site = await about;
      return air.isEmpty && water == null && site == null
          ? (forecast: old, failure: null, downloaded: false)
          : await _store(
              old
                  .withAir(air)
                  .withSea(water)
                  .withSite(site?.or(old.site) ?? old.site),
            );
    }
    // A la vez que el tiempo, y sin poder estropearlo.
    final air = _air?.fetch(place) ?? Future.value(const {});
    final sea = _sea?.fetch(place), about = _siteOf(place, old);
    Future<WeatherLoad> store(Forecast f) async {
      final site = (await about ?? const Site()).or(f.site).or(old?.site);
      return _store(
        f
            .withAir(_orOld(await air, old))
            .withSea(await sea ?? _oldSea(old))
            .withSite(site),
      );
    }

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

  /// La gente que vive allí y su clima. Cada cosa se pregunta una sola vez por lugar.
  Future<Site?> _siteOf(Place place, Forecast? old) async {
    final known = old?.site;
    final people = known?.peopleAsked ?? false ? null : _cities?.siteOf(place);
    final climate = known?.warmth == null ? _climate?.fetch(place) : null;
    final lives = await people, year = await climate;
    return lives == null ? year : lives.or(year);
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

  static Map<DateTime, SeaPoint>? _oldSea(Forecast? old) =>
      old == null || !old.seaAsked
      ? null
      : {
          for (final h in old.hours)
            h.timeUtc: SeaPoint(wave: h.wave, temp: h.seaTemp),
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

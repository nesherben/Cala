import '../core/strings.dart';
import '../core/units.dart';
import '../domain/city_time.dart';
import '../domain/rain_alert.dart';
import 'festive_store.dart';
import 'landscape_store.dart';
import 'place_store.dart';
import 'rain_alerts.dart';
import 'units_store.dart';
import 'weather_repository.dart';
import 'widget_cities.dart';
import 'widget_publisher.dart';

/// Lo que hace Cala con la app cerrada: pide la previsión de la última ciudad elegida,
/// deja al día los widgets, también los de una ciudad fija, y, si toca, avisa de la
/// lluvia. No mira dónde está el móvil.
class BackgroundRefresh {
  const BackgroundRefresh({
    required this._places,
    required this._units,
    required this._festive,
    required this._landscape,
    required this._repository,
    required this._publisher,
    required this._cities,
    required this._alerts,
    required this._clock,
    required this._usualUnits,
  });

  final PlaceStore _places;
  final UnitsStore _units;
  final FestiveStore _festive;
  final LandscapeStore _landscape;
  final WeatherRepository _repository;
  final WidgetPublisher _publisher;
  final WidgetCities _cities;
  final RainAlerts _alerts;
  final DateTime Function() _clock;

  /// Las del país del móvil, mientras no se elijan otras.
  final Units _usualUnits;

  /// Dos avisos seguidos por la misma lluvia molestan.
  static const between = Duration(hours: 6);

  /// De noche no se avisa: de las 22 a las 8 en la hora del móvil.
  static bool isQuiet(DateTime local) => local.hour >= 22 || local.hour < 8;

  Future<void> run() async {
    final stored = await _places.read();
    if (stored == null) return;
    final load = await _repository.load(stored.all[stored.active]);
    // Sin red se queda lo que había: con datos viejos se avisaría mal.
    if (load.failure != null) return;
    final forecast = load.forecast;
    final units = await _units.read() ?? _usualUnits;
    final festive = await _festive.read(), landscape = await _landscape.read();
    await _publisher.publish(
      forecast,
      units,
      festive: festive,
      landscape: landscape,
    );
    await _cities.update(
      stored.all,
      forecast,
      units,
      festive: festive,
      landscape: landscape,
    );
    final now = _clock();
    if (isQuiet(now.toLocal()) || !await _alerts.isOn()) return;
    final rain = rainAhead(forecast, now);
    if (rain == null) return;
    final last = await _alerts.last();
    if (last != null && rain.start.difference(last).abs() < between) return;
    final place = forecast.place;
    await _alerts.show(
      tr.rainAlert(
        rain.sky.label,
        place.isHere && place.spot == null ? null : place.name,
      ),
      tr.rainAlertStart(CityTime(place.timezone).local(rain.start).hour),
      rain.start,
      channel: tr.rainAlerts,
    );
  }
}

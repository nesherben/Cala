import '../core/units.dart';
import '../scene/scene_params.dart';
import 'city_time.dart';
import 'country.dart';
import 'feast.dart';
import 'forecast.dart';
import 'landscape.dart';
import 'moon_phase.dart';
import 'place.dart';
import 'sky_kind.dart';

/// La fase de la luna de esa noche, la de su medianoche: así no cambia a mitad.
double nightPhase(CityTime city, DaySummary day, HourSlot slot) =>
    moonPhase(slot.hour < 12 ? city.startOf(day.date) : city.endOf(day.date));

/// Lo que se celebra ese día donde está [place], no donde está el móvil.
FeastDay? feastAt(CityTime city, Place place, DaySummary day) =>
    feastOn(city, day.date, lat: place.lat, country: countryOf(place.timezone));

/// Traduce una hora de la previsión a lo que entiende la escena.
SceneParams sceneFor(
  CityTime city,
  Place place,
  DaySummary day,
  HourSlot slot, {
  Units units = const Units(),
  FeastDay? feast,
  Landscape land = Landscape.cove,
}) {
  final p = slot.point;
  final rise = day.sunrise, set = day.sunset;
  final (sunrise, sunset) = rise != null && set != null
      ? (city.clockHours(rise, day.date), city.clockHours(set, day.date))
      // Sin amanecer ni anochecer: horas fuera del día, para que la escena se
      // quede siempre de día o siempre de noche.
      : day.alwaysUp
      ? (-2.0, 26.0)
      : (36.0, -12.0);
  final phase = nightPhase(city, day, slot);
  return SceneParams(
    hour: slot.hour.toDouble(),
    sky: p?.sky ?? SkyKind.clear,
    cloud: p?.cloud ?? 0,
    windKmh: p?.windKmh ?? 10,
    windFrom: p?.windFrom,
    sunrise: sunrise,
    sunset: sunset,
    temperature: p == null ? null : units.degrees(p.temp),
    temperatureUnit: units.temperature.letter,
    moonPhase: place.lat < 0 ? 1 - phase : phase,
    celsius: p?.temp,
    feelsLike: p?.feelsLike,
    humidity: p?.humidity,
    gustKmh: p?.gustKmh,
    rainProbability: p?.rainProbability,
    rainMm: p?.rainMm,
    uv: p?.uv,
    aqi: p?.aqi,
    pollen: p?.pollen,
    wave: p?.wave,
    feast: feast?.feast,
    feastDay: feast?.day ?? 1,
    land: land,
  );
}

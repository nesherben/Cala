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

/// Lo elegido para un fondo a gusto que sigue la hora y el tiempo de verdad. Lo que va a
/// `null` se queda como en la aplicación; en [decor], `(null,)` es sin adornos.
typedef WallpaperDesign = ({
  LandscapeChoice? land,
  int? people,
  Season? season,
  (Feast?,)? decor,
});

/// La escena [base], de la previsión [f] y el día [date], con el paisaje de [d].
SceneParams designedScene(
  SceneParams base,
  Forecast f,
  DateTime date,
  WallpaperDesign d,
) {
  final choice = d.land;
  final land = choice == null ? base.land : landscapeOf(f, choice, date);
  return dreamScene(
    base.bare,
    land: land.dressed(size: d.people, season: d.season),
    feast: d.decor?.$1,
    festive: d.decor == null,
  );
}

/// La escena [base] con lo que se elija a mano; lo demás se queda como estaba.
SceneParams dreamScene(
  SceneParams base, {
  double? hour,
  SkyKind? sky,
  Landscape? land,
  double? moon,
  Feast? feast,
  bool festive = true,
}) {
  final other = sky != null && sky != base.sky;
  final wet = other ? sky.isWet : base.sky.isWet;
  // Con nieve, frío; el resto conserva los grados para que Cala lleve lo suyo.
  final warm = other && sky == SkyKind.snow ? -1.0 : base.celsius;
  return SceneParams(
    hour: hour ?? base.hour,
    sky: sky ?? base.sky,
    cloud: other ? sky.usualCloud : base.cloud,
    windKmh: base.windKmh,
    windFrom: base.windFrom,
    sunrise: base.sunrise,
    sunset: base.sunset,
    moonPhase: moon ?? base.moonPhase,
    celsius: warm,
    feelsLike: other && sky == SkyKind.snow ? -3 : base.feelsLike,
    humidity: base.humidity,
    gustKmh: base.gustKmh,
    rainProbability: other ? (wet ? 90 : 0) : base.rainProbability,
    rainMm: other ? (wet ? 1.4 : 0) : base.rainMm,
    // El aire turbio y el polen son del cielo de verdad.
    aqi: other ? null : base.aqi,
    pollen: other ? null : base.pollen,
    wave: base.wave,
    feast: feast ?? (festive ? base.feast : null),
    feastDay: feast == null ? base.feastDay : 1,
    land: land ?? base.land,
  );
}

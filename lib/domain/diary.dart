import 'dart:math' as math;

import '../scene/lcd.dart';
import '../scene/scene_params.dart';
import 'city_time.dart';
import 'forecast.dart';
import 'landscape.dart';
import 'scene_mapping.dart';
import 'sky_kind.dart';
import 'sky_sign.dart';

/// Cómo se ha estado. El nombre se guarda y lo usa `JournalWidget.kt`: no cambiarlo.
/// Cada color es más oscuro que el anterior, para distinguirlos también por la luz.
enum Mood {
  great(0xffffd166, 0xffd8e0bc),
  good(0xff8fd694, 0xffbec7a2),
  okay(0xff63aed4, 0xffa5af89),
  low(0xffa396e0, 0xff8d9772),
  bad(0xffdd6b78, 0xff78825f);

  const Mood(this._color, this._lcd);

  /// [_lcd] es el de la pantalla LCD.
  final int _color, _lcd;

  int get color => lcd ? _lcd : _color;

  /// Para dibujar encima: oscuro en todos, y por eso ningún color lo es.
  int get ink => lcd ? 0xff10150f : 0xff231942;
}

/// El tiempo del momento en que se apunta el día. No dice la ciudad ni sus coordenadas,
/// ni la hora de su amanecer: por dónde se ha estado no se guarda.
class DiaryWeather {
  const DiaryWeather({
    required this.hour,
    required this.sky,
    required this.cloud,
    required this.windKmh,
    required this.temp,
    required this.moon,
    this.day,
  });

  factory DiaryWeather.fromJson(Map<String, dynamic> j) => DiaryWeather(
    hour: (j['hour'] as num).toDouble(),
    sky: SkyKind.values.byName(j['sky'] as String),
    cloud: (j['cloud'] as num).toDouble(),
    windKmh: (j['wind'] as num).toDouble(),
    temp: (j['temp'] as num).toDouble(),
    moon: (j['moon'] as num).toDouble(),
    day: SkySign.values.asNameMap()[j['day']],
  );

  /// Con el sol siempre de siete y media a siete y media.
  static const rise = 7.5, set = 19.5;

  /// Hora de la escena, entre [rise] y [set] si era de día.
  final double hour;
  final SkyKind sky;
  final double cloud, windKmh, temp, moon;

  /// El tiempo de aquel día entero; `null` en lo apuntado antes de la 1.19.1.
  final SkySign? day;

  /// El de su casilla: el del día y, si no se sabe, el del momento.
  SkySign get icon => day ?? SkySign.of(sky, dark: hour < rise || hour > set);

  Map<String, dynamic> toJson() => {
    'hour': hour,
    'sky': sky.name,
    // El que lee el widget.
    'icon': icon.name,
    'day': ?day?.name,
    'cloud': cloud,
    'wind': windKmh,
    'temp': temp,
    'moon': moon,
  };

  /// En el paisaje [land]: el de aquel día no se guarda, porque diría dónde se estuvo.
  SceneParams sceneIn(Landscape land) => SceneParams(
    hour: hour,
    sky: sky,
    cloud: cloud,
    windKmh: windKmh,
    sunrise: rise,
    sunset: set,
    moonPhase: moon,
    celsius: temp,
    land: land,
  );
}

/// Un día apuntado.
class DiaryDay {
  const DiaryDay({
    required this.date,
    required this.minute,
    required this.mood,
    this.note = '',
    this.weather,
  });

  factory DiaryDay.fromJson(Map<String, dynamic> j) => DiaryDay(
    date: DateTime.parse('${j['date']}T00:00:00Z'),
    minute: j['minute'] as int,
    mood: Mood.values.byName(j['mood'] as String),
    note: j['note'] as String? ?? '',
    weather: switch (j['weather']) {
      final Map<String, dynamic> w => DiaryWeather.fromJson(w),
      _ => null,
    },
  );

  static const maxNote = 120;

  /// Día del calendario del móvil, como medianoche UTC.
  final DateTime date;

  /// Minuto del día en que se marcó, con el reloj del móvil.
  final int minute;
  final Mood mood;
  final String note;

  /// `null` si no había previsión.
  final DiaryWeather? weather;

  DiaryDay withNote(String note) => DiaryDay(
    date: date,
    minute: minute,
    mood: mood,
    note: note,
    weather: weather,
  );

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String().substring(0, 10),
    'minute': minute,
    'mood': mood.name,
    if (note.isNotEmpty) 'note': note,
    'weather': ?weather?.toJson(),
  };
}

/// Los días de los dos sitios, por orden. Si uno está en ambos, vale el de [mine].
List<DiaryDay> joinDays(List<DiaryDay> mine, List<DiaryDay> others) => [
  ...{
    for (final d in others) d.date: d,
    for (final d in mine) d.date: d,
  }.values,
]..sort((a, b) => a.date.compareTo(b.date));

/// El día de hoy en el móvil, como medianoche UTC.
DateTime dayOf(DateTime now) {
  final local = now.toLocal();
  return DateTime.utc(local.year, local.month, local.day);
}

/// El tiempo que hace [now], o `null` si la previsión no llega.
DiaryWeather? weatherAt(Forecast f, DateTime now) {
  final city = CityTime(f.place.timezone), today = city.dateOf(now);
  final day = f.days.where((d) => d.date == today).firstOrNull;
  if (day == null) return null;
  final slot = city
      .slots(today, f.hours)
      .where((s) => !s.timeUtc.isAfter(now))
      .lastOrNull;
  final p = slot?.point;
  if (slot == null || p == null) return null;
  final scene = sceneFor(city, f.place, day, slot);
  return DiaryWeather(
    hour: _standardHour(
      city.clockHours(now, today),
      scene.sunrise,
      scene.sunset,
    ),
    sky: p.sky,
    cloud: p.cloud,
    windKmh: p.windKmh ?? 10,
    temp: p.temp,
    moon: scene.moonPhase ?? .5,
    day: day.sign,
  );
}

/// Tres días de [weatherAt], por si no hay red, a la mitad de cada hora.
List<Map<String, dynamic>> diaryHours(Forecast f) => [
  for (final h in f.hours)
    if (h.timeUtc.difference(f.fetchedAt) case final after
        when after.inHours >= -1 && after.inHours < 72)
      if (weatherAt(f, h.timeUtc.add(const Duration(minutes: 30)))
          case final w?)
        {'time': h.timeUtc.millisecondsSinceEpoch, 'weather': w.toJson()},
];

/// La hora que se vería igual con el sol del diario: mismo punto del día o de la noche.
double _standardHour(double hour, double sunrise, double sunset) {
  // Sol de medianoche y noche polar.
  if (sunrise < 0 && sunset > 24) return 13;
  if (sunrise > sunset) return 23;
  const rise = DiaryWeather.rise, set = DiaryWeather.set;
  final at = hour < sunrise
      ? hour / math.max(.1, sunrise) * rise
      : hour < sunset
      ? rise + (hour - sunrise) / math.max(.1, sunset - sunrise) * (set - rise)
      : set + (hour - sunset) / math.max(.1, 24 - sunset) * (24 - set);
  // A cuartos de hora: con más detalle se podría deducir el lugar.
  return ((at * 4).round() / 4).clamp(0, 23.75);
}

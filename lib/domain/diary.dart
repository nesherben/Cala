import 'dart:math' as math;

import '../scene/scene_params.dart';
import 'city_time.dart';
import 'feast.dart';
import 'forecast.dart';
import 'scene_mapping.dart';
import 'sky_kind.dart';

/// Un día del diario: lo justo para volver a dibujarlo. No dice la ciudad ni sus
/// coordenadas, ni la hora de su amanecer: por dónde se ha estado no se guarda.
class DiaryDay {
  const DiaryDay({
    required this.date,
    required this.hour,
    required this.sky,
    required this.cloud,
    required this.windKmh,
    required this.min,
    required this.max,
    required this.moon,
    this.feast,
  });

  factory DiaryDay.fromJson(Map<String, dynamic> j) => DiaryDay(
    date: DateTime.utc(j['y'] as int, j['m'] as int, j['d'] as int),
    hour: (j['hour'] as num).toDouble(),
    sky: SkyKind.values.byName(j['sky'] as String),
    cloud: (j['cloud'] as num).toDouble(),
    windKmh: (j['wind'] as num).toDouble(),
    min: (j['min'] as num).toDouble(),
    max: (j['max'] as num).toDouble(),
    moon: (j['moon'] as num).toDouble(),
    // Una fiesta que ya no exista en otra versión no estropea el día.
    feast: switch (Feast.values.asNameMap()[j['feast']]) {
      final f? => (feast: f, day: j['feastDay'] as int? ?? 1),
      null => null,
    },
  );

  /// Con el sol siempre de siete y media a siete y media.
  static const rise = 7.5, set = 19.5;

  /// Día del calendario, como medianoche UTC.
  final DateTime date;

  /// Hora de la escena, entre [rise] y [set] si era de día.
  final double hour;
  final SkyKind sky;
  final double cloud, windKmh, min, max, moon;
  final FeastDay? feast;

  Map<String, dynamic> toJson() => {
    'y': date.year,
    'm': date.month,
    'd': date.day,
    'hour': hour,
    'sky': sky.name,
    'cloud': cloud,
    'wind': windKmh,
    'min': min,
    'max': max,
    'moon': moon,
    'feast': ?feast?.feast.name,
    'feastDay': ?feast?.day,
  };

  SceneParams scene({bool festive = true}) => SceneParams(
    hour: hour,
    sky: sky,
    cloud: cloud,
    windKmh: windKmh,
    sunrise: rise,
    sunset: set,
    moonPhase: moon,
    celsius: max,
    feast: festive ? feast?.feast : null,
    feastDay: feast?.day ?? 1,
  );
}

/// Lo que la previsión permite apuntar: hoy, con la hora que es, y los días pasados
/// como fueron a mediodía, con su peor cielo.
({DiaryDay? today, List<DiaryDay> past}) diaryFrom(Forecast f, DateTime now) {
  final city = CityTime(f.place.timezone), today = city.dateOf(now);
  DiaryDay? of(DaySummary day) {
    final isToday = day.date == today;
    final slots = city.slots(day.date, f.hours);
    final at = isToday ? now : city.noonOf(day.date);
    final i = slots.lastIndexWhere((s) => !s.timeUtc.isAfter(at));
    final p = i < 0 ? null : slots[i].point;
    if (p == null) return null;
    final scene = sceneFor(city, f.place, day, slots[i]);
    return DiaryDay(
      date: day.date,
      hour: isToday
          ? _standardHour(
              city.clockHours(now, day.date),
              scene.sunrise,
              scene.sunset,
            )
          : 13,
      sky: isToday ? p.sky : day.sky,
      cloud: p.cloud,
      windKmh: p.windKmh ?? 10,
      min: day.min,
      max: day.max,
      moon: scene.moonPhase ?? .5,
      feast: feastAt(city, f.place, day),
    );
  }

  DiaryDay? first;
  final past = <DiaryDay>[];
  for (final day in f.days) {
    if (day.date.isAfter(today)) continue;
    final entry = of(day);
    if (entry == null) continue;
    if (day.date == today) {
      first = entry;
    } else {
      past.add(entry);
    }
  }
  return (today: first, past: past);
}

/// La hora que se vería igual con el sol del diario: mismo punto del día o de la noche.
double _standardHour(double hour, double sunrise, double sunset) {
  // Sol de medianoche y noche polar.
  if (sunrise < 0 && sunset > 24) return 13;
  if (sunrise > sunset) return 23;
  const rise = DiaryDay.rise, set = DiaryDay.set;
  final at = hour < sunrise
      ? hour / math.max(.1, sunrise) * rise
      : hour < sunset
      ? rise + (hour - sunrise) / math.max(.1, sunset - sunrise) * (set - rise)
      : set + (hour - sunset) / math.max(.1, 24 - sunset) * (24 - set);
  // A cuartos de hora: con más detalle se podría deducir el lugar.
  return ((at * 4).round() / 4).clamp(0, 23.75);
}

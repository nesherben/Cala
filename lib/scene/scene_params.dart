import 'dart:math' as math;

import '../domain/feast.dart';
import '../domain/landscape.dart';
import '../domain/sky_kind.dart';

double lerp(double a, double b, double t) => a + (b - a) * t;

double smoothstep(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Lo único que la escena sabe del tiempo.
class SceneParams {
  const SceneParams({
    required this.hour,
    required this.sky,
    required this.cloud,
    required this.windKmh,
    required this.sunrise,
    required this.sunset,
    this.temperature,
    this.temperatureUnit = '',
    this.moonPhase,
    this.celsius,
    this.feelsLike,
    this.humidity,
    this.gustKmh,
    this.windFrom,
    this.rainProbability,
    this.rainMm,
    this.uv,
    this.aqi,
    this.pollen,
    this.wave,
    this.feast,
    this.feastDay = 1,
    this.land = Landscape.cove,
  });

  /// Horas locales con decimales, de 0 a 24.
  final double hour, sunrise, sunset;
  final SkyKind sky;

  /// De 0 a 100.
  final double cloud;
  final double windKmh;

  /// Grados enteros; `null` si no hay dato.
  final int? temperature;

  /// «C» o «F», en pequeño junto a los grados.
  final String temperatureUnit;

  /// 0 nueva, .5 llena; crece por la derecha, así que en el hemisferio sur va al
  /// revés. Con `null`, un cuarto menguante.
  final double? moonPhase;

  /// Para los detalles: siempre en °C, %, km/h y mm, sea cual sea la unidad elegida.
  /// `null` si el servicio no lo da.
  final double? celsius,
      feelsLike,
      humidity,
      gustKmh,
      rainProbability,
      rainMm,
      uv;

  /// De dónde viene el viento, en grados: 0 norte, 90 este.
  final double? windFrom;

  /// Índice europeo de calidad del aire y nivel de polen, de 0 a 3.
  final double? aqi;
  final int? pollen;

  /// Altura de las olas en metros; `null` lejos del mar.
  final double? wave;

  /// Lo que se celebra o la estación, y por cuál de sus días va. Con `null`, la cala
  /// de siempre.
  final Feast? feast;
  final int feastDay;

  /// El paisaje.
  final Landscape land;

  /// La misma cala sin los grados encima.
  SceneParams get bare => SceneParams(
    hour: hour,
    sky: sky,
    cloud: cloud,
    windKmh: windKmh,
    sunrise: sunrise,
    sunset: sunset,
    moonPhase: moonPhase,
    celsius: celsius,
    feelsLike: feelsLike,
    humidity: humidity,
    gustKmh: gustKmh,
    windFrom: windFrom,
    rainProbability: rainProbability,
    rainMm: rainMm,
    uv: uv,
    aqi: aqi,
    pollen: pollen,
    wave: wave,
    feast: feast,
    feastDay: feastDay,
    land: land,
  );

  @override
  bool operator ==(Object other) =>
      other is SceneParams &&
      other.hour == hour &&
      other.sky == sky &&
      other.cloud == cloud &&
      other.windKmh == windKmh &&
      other.sunrise == sunrise &&
      other.sunset == sunset &&
      other.temperature == temperature &&
      other.temperatureUnit == temperatureUnit &&
      other.moonPhase == moonPhase &&
      other.celsius == celsius &&
      other.feelsLike == feelsLike &&
      other.humidity == humidity &&
      other.gustKmh == gustKmh &&
      other.windFrom == windFrom &&
      other.rainProbability == rainProbability &&
      other.rainMm == rainMm &&
      other.uv == uv &&
      other.aqi == aqi &&
      other.pollen == pollen &&
      other.wave == wave &&
      other.feast == feast &&
      other.feastDay == feastDay &&
      other.land == land;

  @override
  int get hashCode => Object.hash(
    hour,
    sky,
    cloud,
    windKmh,
    sunrise,
    sunset,
    temperature,
    temperatureUnit,
    moonPhase,
    celsius,
    feelsLike,
    humidity,
    gustKmh,
    rainProbability,
    rainMm,
    uv,
    aqi,
    pollen,
    wave,
    Object.hash(feast, feastDay, land, windFrom),
  );
}

/// Estado visual: persigue a [SceneParams] poco a poco para que nada salte.
class SceneState {
  double hour = 12, sunrise = 7.5, sunset = 18.5;
  double cloud = 0, rain = 0, snow = 0, fog = 0, storm = 0;

  /// Cielo cubierto sin lluvia: apaga los colores.
  double overcast = 0;
  double wind = 3;

  /// Hacia dónde empuja, como en un mapa con el norte arriba: −1 a la izquierda, 1 a la
  /// derecha y 0 si viene de frente o de espaldas. Sin dato, a la izquierda.
  double blow = -1;

  /// Lo mismo para lo que cuelga de un palo, que nunca se ve del todo de canto.
  double get streamer => (blow < 0 ? -1 : 1) * math.max(.4, blow.abs());

  /// 1 con el cielo tapado del todo: no se ve el disco del sol ni de la luna.
  double cover = 0;
  double moonPhase = .8;

  /// De 0 a 1: humo, torrenteras, manga, sombrilla y luciérnagas.
  double chill = 0, torrent = 0, gust = 0, shade = 0, sultry = 0;

  /// De 0 a 1: aire sucio, que oscurece el cielo; mascarilla del gato, y polen.
  double smog = 0, mask = 0, pollen = 0;

  /// De 0 a 1: mucho calor, mucho frío y día agradable, para el gato.
  double heat = 0, freeze = 0, fair = 0;

  /// De 0 a 1: lo altas que son las olas de verdad.
  double surf = 0;

  /// Los adornos puestos y cuánto se ven, de 0 a 1. Para cambiar de fiesta se quitan
  /// unos y después aparecen otros.
  Feast? feast;
  int feastDay = 1;
  double dress = 0;

  /// El paisaje, el que había antes y cuánto se ve ya el nuevo, de 0 a 1.
  Landscape land = Landscape.cove, landBefore = Landscape.cove;
  double landShown = 1;

  bool has(Decor d) => dress > .02 && (feast?.decor.contains(d) ?? false);

  /// Recorrido del viento acumulado imagen a imagen. Con `null` se calcula como
  /// el prototipo, segundos × viento, que da saltos si el viento cambia.
  double? windRun;

  double run(double seconds) => windRun ?? seconds * wind;

  /// Como [windRun], pero hacia los lados: lo que el viento se ha llevado ya.
  double? windDrift;

  double drift(double seconds) => windDrift ?? seconds * wind * blow;

  /// Avance de cada imagen hacia el valor nuevo: la hora sigue al dedo y el
  /// tiempo cambia más despacio.
  static const step = .16, weatherStep = .07;

  /// 0 de día, 1 de noche.
  double get night {
    double day(double h) =>
        smoothstep(sunrise - 1, sunrise + .6, h) *
        (1 - smoothstep(sunset - .6, sunset + 1, h));
    // Con el sol poniéndose casi a medianoche, el día anterior aún cuenta.
    return 1 - math.max(day(hour), math.max(day(hour + 24), day(hour - 24)));
  }

  void advance(SceneParams p, {bool snap = false}) {
    final e = snap ? 1.0 : weatherStep, quick = snap ? 1.0 : step;
    final wet = switch (p.sky) {
      SkyKind.rain || SkyKind.storm || SkyKind.snow => true,
      _ => false,
    };
    // El centésimo evita quedarse justo en el cambio de hora, como el prototipo.
    // Por el camino corto: de las 23 a las 0 no vuelve a pasar todo el día.
    final ahead = (p.hour + .01 - hour + 12) % 24 - 12;
    hour = (hour + ahead * quick) % 24;
    cloud = lerp(cloud, math.max(p.cloud / 100, wet ? .85 : 0), e);
    // De golpe: de .98 a .02 poco a poco pasaría por llena.
    moonPhase = p.moonPhase ?? .8;
    final gray = p.sky == SkyKind.cloudy;
    cover = lerp(cover, gray || p.cloud > 95 ? 1 : 0, e);
    overcast = lerp(overcast, gray ? 1 : 0, e);
    rain = lerp(rain, switch (p.sky) {
      SkyKind.rain => .75,
      SkyKind.storm => 1,
      _ => 0,
    }, e);
    snow = lerp(snow, p.sky == SkyKind.snow ? 1 : 0, e);
    fog = lerp(fog, p.sky == SkyKind.fog ? 1 : 0, e);
    storm = lerp(storm, p.sky == SkyKind.storm ? 1 : 0, e);
    sunrise = lerp(sunrise, p.sunrise, quick);
    sunset = lerp(sunset, p.sunset, quick);
    if (snap || p.feast == feast || dress < .05) {
      feast = p.feast;
      feastDay = p.feastDay;
      dress = feast == null ? 0 : lerp(snap ? 1 : dress, 1, e);
    } else {
      dress -= dress * e * 2;
    }
    if (snap) {
      land = p.land;
      landShown = 1;
    } else if (landShown < 1) {
      landShown = math.min(1, landShown + .05);
    } else if (p.land != land) {
      landBefore = land;
      land = p.land;
      landShown = .05;
    }
    final felt = p.feelsLike ?? p.celsius, gusts = p.gustKmh ?? 0;
    surf = lerp(surf, smoothstep(.3, 3, p.wave ?? 0), e);
    heat = lerp(heat, felt == null ? 0 : smoothstep(30, 34, felt), e);
    freeze = lerp(freeze, felt == null ? 0 : 1 - smoothstep(-2, 2, felt), e);
    final open = p.sky == SkyKind.clear || p.sky == SkyKind.partly;
    final nice =
        open && felt != null && felt >= 17 && felt <= 30 && p.windKmh < 22;
    fair = lerp(fair, nice ? 1 : 0, e);
    chill = lerp(chill, felt == null ? 0 : 1 - smoothstep(4, 13, felt), e);
    final mm = p.sky == SkyKind.snow ? 0.0 : p.rainMm ?? 0;
    torrent = lerp(torrent, smoothstep(.3, 6, mm), e);
    gust = lerp(gust, smoothstep(20, 65, gusts), e);
    final dry = 1 - smoothstep(30, 60, p.rainProbability ?? 0);
    final calm = 1 - smoothstep(30, 50, math.max(gusts, p.windKmh));
    // Con frío nadie la abre.
    final sun = smoothstep(2, 6, p.uv ?? 0) * (1 - smoothstep(0, .5, chill));
    shade = lerp(shade, wet ? 0 : sun * dry * calm, e);
    final warm = smoothstep(14, 20, p.celsius ?? 0);
    final damp = smoothstep(50, 70, p.humidity ?? 0);
    final still = 1 - smoothstep(12, 25, p.windKmh);
    sultry = lerp(sultry, wet ? 0 : warm * damp * still, e);
    final aqi = p.aqi ?? 0;
    smog = lerp(smog, smoothstep(50, 110, aqi), e);
    mask = lerp(mask, aqi.round() > 60 ? 1 : 0, e);
    pollen = lerp(pollen, (p.pollen ?? 0) / 3, e);
    wind = lerp(wind, p.windKmh.clamp(3.0, 60.0), e);
    final from = p.windFrom;
    blow = lerp(blow, from == null ? -1 : -math.sin(from * math.pi / 180), e);
  }
}

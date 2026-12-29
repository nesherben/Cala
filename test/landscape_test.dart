import 'package:cala/scene/pet_strip.dart';
import 'package:cala/scene/pixel_sweep.dart';

import 'dart:typed_data';
import 'dart:convert';
import 'dart:io';

import 'package:cala/data/climate_api.dart';
import 'package:cala/data/geocoding_api.dart';
import 'package:cala/data/met_norway_api.dart';
import 'package:cala/data/open_meteo_api.dart';
import 'package:cala/data/weather_cache.dart';
import 'package:cala/data/weather_repository.dart';
import 'package:cala/domain/feast.dart';
import 'package:cala/domain/forecast.dart';
import 'package:cala/domain/landscape.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/domain/sound_mix.dart';
import 'package:cala/scene/painters/land_painter.dart';
import 'package:cala/scene/painters/orb_painter.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:cala/scene/scenery.dart';
import 'package:cala/scene/tone_buffer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _madrid = Place(
  name: 'Madrid',
  lat: 40.42,
  lon: -3.7,
  timezone: 'Europe/Madrid',
);

final _day = DateTime.utc(2026, 7, 10);

Forecast _at({
  double? up,
  int? people,
  bool sea = false,
  bool asked = true,
  bool seaAsked = true,
  double lat = 40,
  double lon = 0,
  double? rain,
  double? warmth,
  String timezone = 'Europe/Madrid',
}) => Forecast(
  place: Place(name: 'X', lat: lat, lon: lon, timezone: timezone),
  source: WeatherSource.openMeteo,
  fetchedAt: _day,
  expiresAt: _day,
  seaAsked: seaAsked,
  site: Site(
    elevation: up,
    people: people,
    peopleAsked: asked,
    rain: rain,
    warmth: warmth,
  ),
  hours: [
    HourPoint(
      timeUtc: _day,
      temp: 20,
      feelsLike: 20,
      humidity: 50,
      windKmh: 10,
      rainProbability: 0,
      rainMm: 0,
      cloud: 0,
      sky: SkyKind.clear,
      wave: sea ? .4 : null,
    ),
  ],
  days: const [],
);

Landscape _auto(Forecast f) => landscapeOf(f, LandscapeChoice.auto, _day);

SceneParams _scene(
  Landscape land, {
  double hour = 13,
  SkyKind sky = SkyKind.partly,
  Feast? feast,
}) => SceneParams(
  hour: hour,
  sky: sky,
  cloud: 45,
  windKmh: 20,
  sunrise: 7.5,
  sunset: 18.5,
  celsius: 20,
  feelsLike: 20,
  land: land,
  feast: feast,
);

/// Todos los paisajes con sus variantes extremas.
final _lands = [
  Landscape.cove,
  for (final v in const [-1, 1]) ...[
    Landscape(LandKind.cove, coast: true, green: v),
    for (final kind in const [LandKind.country, LandKind.city])
      Landscape(kind, size: kind == LandKind.city ? 3 : 1, shore: v),
  ],
  for (final style in LandStyle.values)
    for (final (size, coast) in const [(3, true), (4, false)])
      Landscape(LandKind.city, size: size, coast: coast, style: style),
  for (final season in Season.values) ...[
    Landscape(
      LandKind.mountain,
      size: season.index % 3,
      height: season.index % 3,
      season: season,
    ),
    for (final kind in LandKind.values.skip(LandKind.country.index))
      Landscape(kind, size: season.index % 3, season: season),
  ],
];

void main() {
  test('cada sitio tiene el paisaje que le toca', () {
    // Valencia, Madrid, Benasque, un pueblo de costa y uno de interior.
    final port = _auto(_at(up: 15, people: 824340, sea: true));
    expect((port.kind, port.coast, port.size), (LandKind.city, true, 3));
    final capital = _auto(_at(up: 665, people: 3255944));
    expect(
      (capital.kind, capital.coast, capital.size),
      (LandKind.city, false, 4),
    );
    final peaks = _auto(_at(up: 1140, people: 2231));
    expect((peaks.kind, peaks.size, peaks.height), (LandKind.mountain, 1, 1));
    expect(_auto(_at(up: 5, people: 4000, sea: true)), Landscape.cove);
    expect(_auto(_at(up: 300, people: 4000)).kind, LandKind.country);
    // Una ciudad grande a mucha altitud sigue siendo una ciudad.
    expect(_auto(_at(up: 2240, people: 12000000)).kind, LandKind.city);
    // Un sitio tan pequeño que el buscador no sabe cuánta gente tiene.
    expect(_auto(_at(up: 300)).kind, LandKind.country);
  });

  test('cinco tamaños según la gente que vive allí', () {
    int size(int? people, {bool sea = false}) =>
        _auto(_at(up: 300, people: people, sea: sea)).size;
    for (final sea in [false, true]) {
      expect(size(null, sea: sea), 1);
      expect([size(999, sea: sea), size(1000, sea: sea)], [0, 1]);
      expect([size(19999, sea: sea), size(20000, sea: sea)], [1, 2]);
      expect([size(99999, sea: sea), size(100000, sea: sea)], [2, 3]);
      expect([size(999999, sea: sea), size(1000000, sea: sea)], [3, 4]);
    }
    // Con el paisaje elegido a mano, el tamaño más parecido que tenga.
    int chosen(LandscapeChoice c, int people) =>
        landscapeOf(_at(up: 300, people: people), c, _day).size;
    expect(chosen(LandscapeChoice.country, 5000000), 2);
    expect(chosen(LandscapeChoice.city, 200), 3);
    expect(chosen(LandscapeChoice.ice, 200), 1);
  });

  test('la lluvia de la semana cambia la orilla, y la del año, la cala', () {
    Forecast week(double mm, {int hours = 168, bool sea = false}) {
      final f = _at(up: 300, people: 4000, sea: sea);
      return Forecast(
        place: f.place,
        source: f.source,
        fetchedAt: _day,
        expiresAt: _day,
        seaAsked: true,
        site: f.site,
        hours: [
          for (var i = 1; i <= hours; i++)
            HourPoint(
              timeUtc: _day.subtract(Duration(hours: i)),
              temp: 20,
              feelsLike: 20,
              humidity: 50,
              windKmh: 10,
              rainMm: mm / 168,
              cloud: 0,
              sky: SkyKind.clear,
              wave: sea ? .4 : null,
            ),
          // Lo que va a llover no cuenta.
          HourPoint(
            timeUtc: _day.add(const Duration(hours: 5)),
            temp: 20,
            feelsLike: 20,
            humidity: 50,
            windKmh: 10,
            rainMm: 90,
            cloud: 0,
            sky: SkyKind.rain,
          ),
        ],
        days: const [],
      );
    }

    expect(
      [
        for (final mm in [0.0, 10.0, 60.0]) _auto(week(mm)).shore,
      ],
      [-1, 0, 1],
    );
    // Sin la semana entera no se puede decir que no ha llovido.
    expect(_auto(week(0, hours: 40)).shore, 0);
    // En el mar, nada; ni en el oasis, que siempre está seco.
    expect(_auto(week(0, sea: true)).shore, 0);
    expect(landscapeOf(week(0), LandscapeChoice.desert, _day).shore, 0);
    // Es la misma en todos los días que se miran.
    expect(
      landscapeOf(
        week(0),
        LandscapeChoice.auto,
        _day.add(const Duration(days: 5)),
      ).shore,
      -1,
    );
    // Almería, Altea, Nápoles y una costa seca pero fría.
    int green(double rain, double warmth) =>
        _auto(_at(sea: true, people: 4000, rain: rain, warmth: warmth)).green;
    expect(
      [green(250, 19.8), green(422, 18.8), green(1036, 16.7), green(300, 9)],
      [-1, 0, 1, 0],
    );
  });

  test('San Valentín se dibuja en todos los paisajes y tamaños', () {
    final engine = SceneEngine(216, 264);
    for (final kind in LandKind.values) {
      for (final size in kind == LandKind.city ? [3, 4] : [0, 1, 2]) {
        final state = SceneState()
          ..advance(
            _scene(Landscape(kind, size: size), feast: Feast.valentine),
            snap: true,
          );
        engine.render(state, 3);
      }
    }
  });

  test('el clima también cuenta, con datos de sitios reales', () {
    LandKind at(
      double lat,
      double rain,
      double warmth, {
      double up = 100,
      int people = 5000,
      bool sea = false,
      String timezone = 'Europe/Madrid',
    }) => _auto(
      _at(
        lat: lat,
        rain: rain,
        warmth: warmth,
        up: up,
        people: people,
        sea: sea,
        timezone: timezone,
      ),
    ).kind;
    const africa = 'Africa/Nairobi', bali = 'Asia/Makassar';
    expect(at(31.1, 111, 23, up: 698), LandKind.desert); // Merzouga
    expect(at(-22.9, 90, 15.4, up: 2443), LandKind.desert); // Atacama
    expect(at(-4.2, 3248, 25.8), LandKind.jungle); // Leticia
    expect(at(-8.5, 2545, 24.6, timezone: bali), LandKind.rice); // Ubud
    expect(at(-1.5, 2545, 24.6, people: 90, timezone: bali), LandKind.jungle);
    expect(at(-2.4, 685, 22.1, up: 1521, timezone: africa), LandKind.savanna);
    expect(at(16.9, 734, 19.4, up: 1682), LandKind.mountain); // Oaxaca
    expect(at(-16.5, 1981, 23.2, sea: true), LandKind.tropic); // Bora Bora
    expect(at(67.9, 1362, 6, sea: true), LandKind.north); // Lofoten
    expect(at(78.2, 598, -3.5, sea: true), LandKind.ice); // Svalbard
    expect(at(46, 1113, 4.2, up: 1608), LandKind.mountain); // Zermatt
    expect(at(40.4, 418, 12.6, up: 1122), LandKind.mountain); // Albarracín
    expect(at(43, 1111, 12.8), LandKind.country); // Lugo
    const spain = 'Europe/Madrid', france = 'Europe/Paris';
    expect(at(37.4, 546, 17.4, up: 636), LandKind.vineyard); // Priego
    expect(
      at(-33.9, 1007, 17.4, timezone: 'Africa/Johannesburg'),
      LandKind.vineyard, // Stellenbosch
    );
    expect(
      at(47.9, 1269, 8.9, up: 858, timezone: 'Europe/Berlin'),
      LandKind.forest, // Titisee
    );
    expect(
      at(61.9, 763, 5.5, timezone: 'Europe/Helsinki'),
      LandKind.forest, // Savonlinna, tierra adentro
    );
    expect(
      at(53, 1913, 11.2, sea: true, timezone: 'Europe/Dublin'),
      LandKind.atlantic, // Doolin
    );
    expect(at(43.4, 1470, 15.7, sea: true), LandKind.atlantic); // Llanes
    expect(at(48.3, 1244, 13, sea: true, timezone: france), LandKind.atlantic);
    expect(
      at(44.1, 1754, 16.5, sea: true, timezone: 'Europe/Rome'),
      LandKind.cove, // Cinque Terre
    );
    expect(at(42.3, 602, 17.1, sea: true, timezone: spain), LandKind.cove);
    expect(
      at(47.2, 384, 3.3, up: 1466, timezone: 'Asia/Ulaanbaatar'),
      LandKind.steppe, // Karakorum
    );
    expect(at(43, 384, 8, up: 300), LandKind.country); // Fuera de Asia, no.
    expect(
      at(-20.5, 330, 8.7, up: 3667, timezone: 'America/La_Paz'),
      LandKind.plateau, // Uyuni
    );
    expect(
      at(52.7, 1014, 11.2, timezone: 'Europe/Amsterdam'),
      LandKind.canals, // Giethoorn
    );
    // La ciudad manda sobre el clima, y sin clima vale lo demás.
    expect(at(25.2, 60, 28, people: 3000000), LandKind.city); // Dubái
  });

  test('el clima es la media de varios años enteros', () {
    String body(int days) => jsonEncode({
      'daily': {
        'precipitation_sum': [for (var i = 0; i < days; i++) i.isEven ? 2 : 0],
        'temperature_2m_mean': [for (var i = 0; i < days; i++) 20, null],
      },
    });
    final site = ClimateApi.parse(body(730))!;
    expect(site.rain, closeTo(365.25, .5));
    expect((site.warmth, site.peopleAsked), (20, false));
    expect(ClimateApi.parse(body(100)), isNull);
  });

  group('el viento', () {
    SceneState state(double? from, double wind, [LandKind? kind]) =>
        SceneState()..advance(
          SceneParams(
            hour: 13,
            sky: SkyKind.clear,
            cloud: 0,
            windKmh: wind,
            windFrom: from,
            sunrise: 7,
            sunset: 20,
            land: Landscape(kind ?? LandKind.cove, season: Season.summer),
          ),
          snap: true,
        );

    test('empuja hacia donde va, con el norte arriba', () {
      expect(state(270, 20).blow, closeTo(1, .001)); // Del oeste, a la derecha.
      expect(state(90, 20).blow, closeTo(-1, .001));
      expect(state(0, 20).blow, closeTo(0, .001));
      expect(state(null, 20).blow, -1);
      expect(state(270, 20).drift(2), closeTo(40, .01));
    });

    test('mueve la tierra de todos los paisajes menos la cala', () {
      const w = 216, h = 278;
      // Puntos de tierra que cambian en tres segundos, sin contar las gaviotas.
      int moved(LandKind kind, double wind) {
        final engine = SceneEngine(w, h), s = state(270, wind, kind);
        engine.render(s, 5);
        final before = engine.pixels.toList();
        final points = <int>{};
        for (var i = 1; i <= 6; i++) {
          engine.render(s, 5 + i / 2);
          for (var p = 105 * w; p < 164 * w; p++) {
            if (engine.pixels[p] != before[p]) points.add(p);
          }
        }
        return points.length;
      }

      for (final kind in LandKind.values.skip(1)) {
        final gale = moved(kind, 45);
        expect(gale, greaterThan(60), reason: kind.name);
        expect(gale, greaterThan(moved(kind, 4)), reason: kind.name);
      }
    });
  });

  test('sin saber cómo es el sitio, la cala', () {
    expect(_auto(_at(up: 665, people: 3255944, asked: false)), Landscape.cove);
    expect(_auto(_at(up: 665, people: 900, seaAsked: false)), Landscape.cove);
  });

  test('lo elegido manda, con las variantes del lugar', () {
    final f = _at(up: 1700, people: 5000000, timezone: 'Asia/Tokyo');
    final cove = landscapeOf(f, LandscapeChoice.cove, _day);
    expect((cove.kind, cove.coast, cove.size), (LandKind.cove, true, 2));
    final peaks = landscapeOf(f, LandscapeChoice.mountain, _day);
    expect(
      (peaks.kind, peaks.height, peaks.style),
      (LandKind.mountain, 2, LandStyle.asia),
    );
    final fields = landscapeOf(f, LandscapeChoice.country, _day);
    expect((fields.kind, fields.coast), (LandKind.country, false));
  });

  test('la estación va con el hemisferio', () {
    expect(seasonOf(40, _day), Season.summer);
    expect(seasonOf(-34, _day), Season.winter);
    expect(seasonOf(4, DateTime.utc(2026, 1, 10)), Season.summer);
    expect(seasonOf(-34, DateTime.utc(2026, 12, 10)), Season.summer);
    expect(seasonOf(40, DateTime.utc(2026, 12, 10)), Season.winter);
  });

  test('la gente es la del que está ahí, no la de su tocayo', () {
    const body =
        '{"results":['
        '{"name":"Toledo","latitude":41.66,"longitude":-83.55,"population":270871},'
        '{"name":"Toledo","latitude":39.86,"longitude":-4.02,"population":85449}]}';
    Place at(double lat, double lon) =>
        Place(name: 'Toledo', lat: lat, lon: lon, timezone: 'UTC');
    expect(GeocodingApi.parseSite(body, at(39.86, -4.03)).people, 85449);
    // Un barrio con el mismo nombre, más cerca, no gana a la ciudad.
    const twins =
        '{"results":[{"name":"Toledo","latitude":39.86,"longitude":-4.03},'
        '{"name":"Toledo","latitude":39.88,"longitude":-4.02,"population":85449},'
        '{"name":"Toledillo","latitude":39.86,"longitude":-4.03,"population":9}]}';
    expect(GeocodingApi.parseSite(twins, at(39.86, -4.03)).people, 85449);
    final lost = GeocodingApi.parseSite(body, at(0, 0));
    expect((lost.people, lost.peopleAsked), (null, true));
  });

  test('lo que se sabe del sitio se guarda y no se pierde', () {
    final f = _at(up: 665, people: 100), back = Forecast.fromJson(f.toJson());
    expect((back.site!.elevation, back.site!.people), (665, 100));
    expect(back.site!.peopleAsked, isTrue);
    const year = Site(rain: 400, warmth: 13);
    final both = back.site!.or(year);
    expect((both.people, both.rain, both.warmth), (100, 400, 13));
    expect(Site.fromJson(both.toJson()).warmth, 13);
    final merged = const Site(elevation: 700).or(back.site);
    expect(
      (merged.elevation, merged.people, merged.peopleAsked),
      (700, 100, true),
    );
  });

  test('la gente se pregunta una vez, y otra si falló', () async {
    final folder = Directory.systemTemp.createTempSync('cala');
    addTearDown(() => folder.deleteSync(recursive: true));
    var asked = 0, broken = true;
    final client = MockClient((r) async {
      if (r.url.host.startsWith('geocoding')) {
        asked++;
        return broken
            ? http.Response('', 500)
            : http.Response(
                '{"results":[{"name":"Madrid","latitude":40.42,'
                '"longitude":-3.7,"population":3255944}]}',
                200,
              );
      }
      return http.Response(
        File('test/data/open_meteo_madrid.json').readAsStringSync(),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final data = OpenMeteoApi.parse(
      File('test/data/open_meteo_madrid.json').readAsStringSync(),
      _madrid,
      _day,
    );
    var now = data.hours.first.timeUtc;
    final repo = WeatherRepository(
      openMeteo: OpenMeteoApi(client),
      metNorway: MetNorwayApi(client, contact: ''),
      cache: WeatherCache(() async => folder),
      clock: () => now,
      cities: GeocodingApi(client),
    );
    final first = (await repo.load(_madrid)).forecast;
    expect(first.site!.peopleAsked, isFalse);
    broken = false;
    final second = (await repo.load(_madrid)).forecast;
    expect((second.site!.people, asked), (3255944, 2));
    now = now.add(const Duration(hours: 1));
    final third = (await repo.load(_madrid)).forecast;
    expect((third.site!.people, asked), (3255944, 2));
  });

  test('todos se dibujan en cualquier formato, y Cala se ve', () {
    for (final (w, h) in const [
      (72, 26),
      (92, 52),
      (200, 90),
      (216, 278),
      (411, 300),
    ]) {
      for (final land in _lands) {
        final e = SceneEngine(w, h);
        for (final (hour, sky) in const [
          (13.0, SkyKind.partly),
          (2.0, SkyKind.storm),
        ]) {
          final s = SceneState()
            ..advance(_scene(land, hour: hour, sky: sky), snap: true);
          e.render(s, 7.1);
          expect(
            e.pixels.toSet().length,
            inInclusiveRange(3, 5),
            reason: '$w×$h ${land.kind}',
          );
        }
      }
    }
  });

  test('en los formatos pequeños nada tapa el sol del mediodía', () {
    final noise = Scenery().noise;
    for (final (w, h) in const [(92, 52), (200, 90), (92, 106)]) {
      for (final land in _lands) {
        final b = ToneBuffer(w, h, land: land);
        final s = SceneState()..advance(_scene(land), snap: true);
        final g = orbGlow(b, s)!;
        paintLand(b, landRelief(b, noise), landLook(b, s, g), noise);
        expect(
          b.tones[g.y.round() * w + g.x.round()],
          lessThan(0),
          reason: '$w×$h ${land.kind} ${land.style}',
        );
      }
    }
  });

  test('el widget del gato tiene el fondo de cada paisaje', () {
    Uint32List strip(LandKind kind) => petStrip(
      SceneState()..advance(
        SceneParams(
          hour: 13,
          sky: SkyKind.clear,
          cloud: 0,
          windKmh: 5,
          sunrise: 7,
          sunset: 19,
          land: Landscape(kind),
        ),
        snap: true,
      ),
    );
    // De esta forma saca `WidgetPainter.kt` el ancho de cada imagen, también en tiras viejas.
    expect(petWidth * 5, petHeight * 4);
    final across = petSheet.$1;
    final cove = strip(LandKind.cove);
    for (final kind in LandKind.values.skip(1)) {
      final other = strip(kind);
      var changed = 0;
      for (var y = 0; y < petHeight; y++) {
        for (var x = 0; x < petWidth; x++) {
          final same = cove[y * across + x] == other[y * across + x];
          if (!same) changed++;
          // La cabeza y lo de alrededor quedan despejados.
          if (y < 84 && x > 35 && x < 80) expect(same, isTrue, reason: '$kind');
        }
      }
      expect(changed, greaterThan(200), reason: '$kind');
    }
  });

  test(
    'al cambiar de paisaje, se vacía y el nuevo se construye punto a punto',
    () {
      const w = 96, h = 124;
      final now = Uint32List(w * h)..fillRange(0, w * h, 2);
      final sweep = PixelSweep(1, w, w * h);
      int fresh(int row) => [
        for (var i = row * w; i < (row + 1) * w; i++)
          if (sweep.pixels[i] == 2) i,
      ].length;
      var steps = 0;
      while (!sweep.isOver) {
        final low = fresh(h - 1), high = fresh(0);
        sweep.advance(now);
        steps++;
        expect(sweep.pixels.every((p) => p == 1 || p == 2), isTrue);
        expect(fresh(h - 1), greaterThanOrEqualTo(low));
        expect(fresh(0), greaterThanOrEqualTo(high));
        expect(fresh(h - 1), greaterThanOrEqualTo(fresh(0)));
      }
      // Tres cuartos de segundo, y acaba entero.
      expect(steps, 12);
      expect(sweep.pixels.every((p) => p == 2), isTrue);
    },
  );

  test('tierra adentro casi no se oye el agua ni suena la sirena', () {
    double waves(Landscape l) => soundMix(_scene(l))[SoundLayer.waves]!;
    expect(
      waves(const Landscape(LandKind.country)),
      lessThan(waves(Landscape.cove) / 2),
    );
    final fog = soundMix(
      _scene(const Landscape(LandKind.mountain), sky: SkyKind.fog),
    );
    expect(fog, isNot(contains(SoundLayer.horn)));
  });

  test('el fondo propio de una ciudad se puede apagar', () {
    addTearDown(() => townsOn = true);
    final paris = _at(people: 2000000, lat: 48.857, lon: 2.352);
    final lucerne = _at(people: 80000, lat: 47.05, lon: 8.305, warmth: 9.5);
    // El buscador solo le cuenta a Venecia la gente de las islas.
    final venice = _at(people: 51298, lat: 45.44, lon: 12.33, warmth: 14);
    expect(_auto(venice).town, Town.venice);
    // Un pueblo a las afueras de una grande sigue siendo un pueblo.
    final suburb = _at(people: 20000, lat: 48.8, lon: 2.4);
    expect(_auto(paris).town, Town.paris);
    expect(_auto(lucerne).town, Town.lucerne);
    expect(_auto(suburb).kind, isNot(LandKind.city));
    townsOn = false;
    expect(_auto(paris).kind, LandKind.city);
    expect(_auto(paris).town, isNull);
    expect(_auto(lucerne).kind, isNot(LandKind.city));
  });
}

import 'dart:math' as math;

import 'country.dart';
import 'forecast.dart';

/// Los paisajes que sabe dibujar la escena. En todos está Cala.
enum LandKind {
  cove,
  city,
  mountain,
  country,
  desert,
  jungle,
  north,
  tropic,
  savanna,
  rice,
  ice,
  vineyard,
  forest,
  atlantic,
  steppe,
  plateau,
  canals,
}

/// Forma de los tejados y del edificio que manda, según la parte del mundo.
enum LandStyle { south, north, east, asia, america }

/// Ciudades con perfil propio, reinterpretado al estilo de la cala: dónde está el centro y
/// hasta cuántos kilómetros vale.
enum Town {
  paris(48.857, 2.352, 15),
  newYork(40.72, -73.98, 25),
  tokyo(35.69, 139.75, 30),
  london(51.507, -.128, 25),
  cairo(30.03, 31.22, 25),
  rome(41.893, 12.483, 15),
  // Sin llegar a Oakland, al otro lado de la bahía.
  sanFrancisco(37.765, -122.44, 11),
  rio(-22.93, -43.25, 25),
  venice(45.437, 12.335, 6),
  istanbul(41.02, 28.98, 30),
  moscow(55.752, 37.618, 30),
  athens(37.972, 23.727, 15),
  beijing(39.91, 116.4, 30),
  amsterdam(52.372, 4.895, 10),
  barcelona(41.39, 2.165, 9),
  berlin(52.517, 13.39, 22),
  prague(50.085, 14.42, 14),
  madrid(40.42, -3.695, 12),
  // Sin cruzar el río.
  lisbon(38.74, -9.155, 6.6),
  hongKong(22.3, 114.17, 18),
  bangkok(13.752, 100.5, 25),
  kyoto(35.005, 135.765, 12),
  jerusalem(31.785, 35.22, 7),
  dubai(25.17, 55.25, 18),
  capeTown(-33.94, 18.45, 18),
  seville(37.389, -5.985, 7),
  granada(37.177, -3.595, 5.5),
  florence(43.77, 11.25, 6),
  budapest(47.5, 19.06, 14),
  edinburgh(55.95, -3.2, 8),
  copenhagen(55.68, 12.57, 9),
  lucerne(47.05, 8.305, 5),
  agra(27.175, 78.03, 10),
  marrakech(31.63, -7.99, 10),
  mexicoCity(19.42, -99.14, 20),
  sydney(-33.87, 151.21, 18),
  washington(38.9, -77.03, 10),
  vienna(48.208, 16.372, 12),
  krakow(50.061, 19.937, 9),
  bergen(60.392, 5.324, 9),
  quebec(46.813, -71.21, 9),
  havana(23.137, -82.36, 12),
  cartagena(10.41, -75.52, 10),
  cusco(-13.525, -71.97, 8),
  buenosAires(-34.61, -58.39, 12),
  kathmandu(27.71, 85.32, 7),
  samarkand(39.654, 66.96, 8),
  hanoi(21.03, 105.85, 12),
  seoul(37.56, 126.98, 16),
  zanzibar(-6.163, 39.195, 8);

  const Town(this.lat, this.lon, this.reach);
  final double lat, lon, reach;

  /// La que hay en esas coordenadas, o `null`.
  static Town? at(double lat, double lon) {
    for (final t in values) {
      final y = (lat - t.lat) * 111.2;
      final x = (lon - t.lon) * 111.2 * math.cos(t.lat * math.pi / 180);
      if (x * x + y * y <= t.reach * t.reach) return t;
    }
    return null;
  }
}

enum Season { spring, summer, autumn, winter }

/// Un paisaje con sus variantes. De la cala solo cambia el pueblo.
class Landscape {
  const Landscape(
    this.kind, {
    this.coast = false,
    this.size = 1,
    this.height = 1,
    this.style = LandStyle.south,
    this.season = Season.summer,
    this.shore = 0,
    this.green = 0,
    this.town,
  });

  static const cove = Landscape(LandKind.cove, coast: true);

  final LandKind kind;

  /// Con mar en vez de río o lago.
  final bool coast;

  /// Gente que vive allí: 0 aldea, 1 pueblo, 2 ciudadela, 3 urbe y 4 gran capital. Las dos
  /// últimas, solo en el paisaje de ciudad. Y altura de los montes, de 0 a 2.
  final int size, height;
  final LandStyle style;
  final Season season;

  /// La orilla del agua dulce según lo que ha llovido en la semana: -1 seca, 0 normal y 1
  /// cubierta. Y el monte de la cala según lo que llueve al año: -1 palmeras y roca, 0 pinos
  /// y cipreses, 1 arboleda.
  final int shore, green;

  /// Solo en el paisaje de ciudad.
  final Town? town;

  /// El mismo con otra gente u otra estación, si ese paisaje las distingue.
  Landscape dressed({int? size, Season? season}) => Landscape(
    kind,
    coast: coast,
    size: sizesOf(kind).contains(size) ? size! : this.size,
    height: height,
    style: style,
    season: seasonsOf(kind).contains(season) ? season! : this.season,
    shore: shore,
    green: green,
    town: town,
  );

  @override
  bool operator ==(Object other) =>
      other is Landscape &&
      other.kind == kind &&
      other.coast == coast &&
      other.size == size &&
      other.height == height &&
      other.style == style &&
      other.season == season &&
      other.shore == shore &&
      other.green == green &&
      other.town == town;

  @override
  int get hashCode =>
      Object.hash(kind, coast, size, height, style, season, shore, green, town);
}

/// Los tamaños de población que se distinguen en un paisaje.
List<int> sizesOf(LandKind kind) => switch (kind) {
  LandKind.city => const [3, 4],
  LandKind.ice || LandKind.canals => const [],
  _ => const [0, 1, 2],
};

/// Las estaciones que se distinguen en un paisaje: en el norte, solo si hay nieve.
List<Season> seasonsOf(LandKind kind) => switch (kind) {
  LandKind.country ||
  LandKind.mountain ||
  LandKind.rice ||
  LandKind.vineyard ||
  LandKind.steppe ||
  LandKind.canals => Season.values,
  LandKind.north => const [Season.summer, Season.winter],
  _ => const [],
};

/// Lo que se elige en los ajustes.
enum LandscapeChoice {
  auto,
  cove(LandKind.cove),
  city(LandKind.city),
  mountain(LandKind.mountain),
  country(LandKind.country),
  desert(LandKind.desert),
  jungle(LandKind.jungle),
  north(LandKind.north),
  tropic(LandKind.tropic),
  savanna(LandKind.savanna),
  rice(LandKind.rice),
  ice(LandKind.ice),
  vineyard(LandKind.vineyard),
  forest(LandKind.forest),
  atlantic(LandKind.atlantic),
  steppe(LandKind.steppe),
  plateau(LandKind.plateau),
  canals(LandKind.canals);

  const LandscapeChoice([this.kind]);

  /// `null` en «Según el lugar».
  final LandKind? kind;
}

/// Desde cuánta gente es una ciudad y desde qué altitud, montaña.
const _cityFrom = 100000, _mountainFrom = 900.0, _plateauFrom = 3000.0;

/// Lluvia al año en milímetros y temperatura media.
const _dryUnder = 280.0, _wetFrom = 1800.0;

/// Con menos lluvia al año, la cala es de palmeras, si además no hace frío; con más, de
/// arboleda.
const _palmsUnder = 400.0, _palmsWarm = 15.0, _leafyFrom = 900.0;

/// Milímetros en siete días: con menos, la orilla se seca; con más, el agua la cubre.
const _shoreDry = 1.0, _shoreFull = 50.0;
const _iceUnder = -2.5, _coldUnder = 6.3, _hotFrom = 23.0;

/// Si las ciudades de [Town] salen con su fondo; si no, con el paisaje calculado. Se lee de
/// lo guardado al arrancar, como `lcd`, y se pasa a mano a los demás isolates.
bool townsOn = true;

/// Las que lo tienen aunque no lleguen a [_cityFrom].
const _small = {Town.lucerne, Town.venice};

/// El paisaje del lugar de [f] el día [date]. Si aún no se sabe cómo es, la cala.
Landscape landscapeOf(Forecast f, LandscapeChoice choice, DateTime date) {
  final site = f.site, people = site?.people ?? 0, up = site?.elevation;
  final rain = site?.rain, warmth = site?.warmth;
  final country = countryOf(f.place.timezone);
  bool among(String list) => country != null && list.contains(country);
  final LandKind kind;
  if (choice.kind case final chosen?) {
    kind = chosen;
  } else if (site == null || !site.peopleAsked || !f.seaAsked) {
    return Landscape.cove;
  } else if (people >= _cityFrom ||
      // Pequeñas, pero con fondo propio.
      townsOn && _small.contains(Town.at(f.place.lat, f.place.lon))) {
    kind = LandKind.city;
  } else if (country == 'NL') {
    kind = LandKind.canals;
  } else if (warmth != null && warmth < _iceUnder && f.place.lat.abs() >= 55) {
    kind = LandKind.ice;
  } else if (warmth != null &&
      warmth < _coldUnder &&
      // Más al sur, ese frío es de alta montaña; tierra adentro, de bosque.
      f.place.lat.abs() >= (f.hasSea ? 55 : 65)) {
    kind = LandKind.north;
  } else if (f.hasSea) {
    kind = warmth != null && warmth >= _hotFrom
        ? LandKind.tropic
        : rain != null &&
              warmth != null &&
              rain >= 1100 &&
              warmth < 15.8 &&
              among(_atlantic)
        ? LandKind.atlantic
        : LandKind.cove;
  } else if (up != null && up >= _plateauFrom) {
    kind = LandKind.plateau;
  } else if (rain != null &&
      warmth != null &&
      rain < _dryUnder &&
      warmth > 12) {
    kind = LandKind.desert;
  } else if (rain != null && warmth != null && rain > _wetFrom && warmth > 21) {
    // En Asia, donde hay pueblo hay arrozales.
    kind = people >= 1000 && _grows(f) ? LandKind.rice : LandKind.jungle;
  } else if (rain != null &&
      warmth != null &&
      rain > 1000 &&
      warmth > 15 &&
      _grows(f)) {
    kind = LandKind.rice;
  } else if (warmth != null &&
      warmth > 19 &&
      f.place.timezone.startsWith('Africa/')) {
    kind = LandKind.savanna;
  } else if (rain != null &&
      warmth != null &&
      rain < 500 &&
      warmth < 9 &&
      among(_grassland)) {
    kind = LandKind.steppe;
  } else if (up != null && up >= _mountainFrom) {
    kind = LandKind.mountain;
  } else if (rain != null &&
      warmth != null &&
      rain < 1100 &&
      warmth >= 13 &&
      warmth < 19.5 &&
      among(_wine)) {
    kind = LandKind.vineyard;
  } else if (rain != null && warmth != null && rain >= 700 && warmth < 10.2) {
    kind = LandKind.forest;
  } else {
    kind = LandKind.country;
  }
  // Sin el dato, un pueblo. En el hielo y los canales, las casas son siempre las mismas.
  final lives = site?.people;
  final level = lives == null
      ? 1
      : _step(lives, const [1000, 20000, _cityFrom, 1000000]);
  final size = switch (kind) {
    LandKind.city => math.max(3, level),
    LandKind.ice || LandKind.canals => 1,
    _ => math.min(2, level),
  };
  if (kind == LandKind.cove) {
    return Landscape(
      LandKind.cove,
      coast: true,
      size: size,
      green: rain == null || warmth == null
          ? 0
          : rain >= _leafyFrom
          ? 1
          : rain < _palmsUnder && warmth >= _palmsWarm
          ? -1
          : 0,
    );
  }
  final coast =
      kind == LandKind.tropic ||
      f.hasSea &&
          const {
            LandKind.city,
            LandKind.north,
            LandKind.ice,
            LandKind.atlantic,
            LandKind.canals,
          }.contains(kind);
  return Landscape(
    kind,
    coast: coast,
    shore: coast || _still.contains(kind) ? 0 : _shoreOf(f),
    size: size,
    height: kind != LandKind.mountain || up == null
        ? 1
        : _step(up, const [1100, 1600]),
    style: _styleOf(countryOf(f.place.timezone)),
    season: seasonOf(f.place.lat, date),
    town: townsOn && kind == LandKind.city
        ? Town.at(f.place.lat, f.place.lon)
        : null,
  );
}

/// Donde la orilla no cambia: el oasis, el hielo, los arrozales y los canales, que ya están
/// siempre secos, helados o llenos.
const _still = {LandKind.desert, LandKind.ice, LandKind.rice, LandKind.canals};

/// Cómo está la orilla por lo que ha llovido en los siete días antes de la previsión. Es la
/// misma en todos los días que se miran: si no, el paisaje se reharía al pasar de uno a otro.
int _shoreOf(Forecast f) {
  final from = f.fetchedAt.subtract(const Duration(days: Forecast.pastDays));
  var known = 0, total = 0.0;
  for (final h in f.hours) {
    final mm = h.rainMm;
    if (mm == null ||
        h.timeUtc.isBefore(from) ||
        h.timeUtc.isAfter(f.fetchedAt)) {
      continue;
    }
    known++;
    total += mm;
  }
  if (total >= _shoreFull) return 1;
  // Con media semana sin datos no se puede decir que no ha llovido.
  return known >= 150 && total < _shoreDry ? -1 : 0;
}

/// Costas del Atlántico y las que se les parecen, tierras de vino y de olivos, y estepas.
const _atlantic = 'ES PT FR GB IE IM JE GG NO DK FO NZ CL';
const _wine =
    'ES PT IT FR GR HR SI AL ME MK CY MT TR LB IL DZ MA TN CL AR ZA AU';
const _grassland = 'MN KZ KG CN RU UZ TJ TM';

/// Si es tierra de arroz.
bool _grows(Forecast f) {
  final country = countryOf(f.place.timezone);
  return _styleOf(country) == LandStyle.asia ||
      const {'IN', 'BD', 'LK'}.contains(country);
}

/// Cuántos escalones ha pasado [value].
int _step(num value, List<num> from) => from.where((s) => value >= s).length;

/// Cerca del ecuador no hay invierno: siempre verde.
Season seasonOf(double lat, DateTime date) {
  if (lat.abs() < 23.5) return Season.summer;
  final month = lat < 0 ? (date.month + 5) % 12 + 1 : date.month;
  return switch (month) {
    3 || 4 || 5 => Season.spring,
    6 || 7 || 8 => Season.summer,
    9 || 10 || 11 => Season.autumn,
    _ => Season.winter,
  };
}

const _styles = {
  LandStyle.asia:
      'CN JP KR KP TW HK MO MN VN TH LA KH MM SG MY ID PH BT NP TL BN',
  LandStyle.east:
      'MA DZ TN LY EG SA AE QA KW BH OM YE JO SY LB IQ IR IL PS TR AF PK IN BD '
      'LK UZ TM TJ KG KZ AZ SD MR EH MV',
  LandStyle.america: 'US CA AU NZ',
  LandStyle.north:
      'GB IE IS NO SE FI DK EE LV LT PL DE NL BE LU AT CH LI CZ SK HU RU BY UA '
      'MD RO GL FO JE GG IM AX SJ',
};

LandStyle _styleOf(String? country) => _styles.entries
    .firstWhere(
      (e) => country != null && e.value.split(' ').contains(country),
      orElse: () => const MapEntry(LandStyle.south, ''),
    )
    .key;

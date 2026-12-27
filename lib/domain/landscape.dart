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

  @override
  bool operator ==(Object other) =>
      other is Landscape &&
      other.kind == kind &&
      other.coast == coast &&
      other.size == size &&
      other.height == height &&
      other.style == style &&
      other.season == season;

  @override
  int get hashCode => Object.hash(kind, coast, size, height, style, season);
}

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
const _iceUnder = -2.5, _coldUnder = 6.3, _hotFrom = 23.0;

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
  } else if (people >= _cityFrom) {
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
    return Landscape(LandKind.cove, coast: true, size: size);
  }
  return Landscape(
    kind,
    coast:
        kind == LandKind.tropic ||
        f.hasSea &&
            const {
              LandKind.city,
              LandKind.north,
              LandKind.ice,
              LandKind.atlantic,
              LandKind.canals,
            }.contains(kind),
    size: size,
    height: kind != LandKind.mountain || up == null
        ? 1
        : _step(up, const [1100, 1600]),
    style: _styleOf(countryOf(f.place.timezone)),
    season: seasonOf(f.place.lat, date),
  );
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

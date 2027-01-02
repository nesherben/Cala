import '../domain/air.dart';
import '../domain/alert_plan.dart';
import '../domain/backup.dart';
import '../domain/diary.dart';
import '../domain/feast.dart';
import '../domain/forecast.dart';
import '../domain/landscape.dart';
import '../domain/wallpaper_spot.dart';
import '../domain/weather_news.dart';

/// Quien firma la aplicación.
const authorName = 'Nestor Hernandez';

/// Los textos en el idioma del móvil. En inglés mientras no se elija otro.
Strings tr = const Strings('en');

/// El primero de los idiomas del móvil, por orden, que tenga Cala; si no hay
/// ninguno, el inglés. Es lo mismo que hace Android con los textos del widget.
String pickLanguage(Iterable<String> codes) =>
    codes.firstWhere(Strings.codes.contains, orElse: () => 'en');

/// Cada texto con sus dos versiones juntas, para que no falte ninguna. Los del
/// widget están en `android/app/src/main/res/values` y `values-es`.
class Strings {
  const Strings(this.code);

  static const codes = ['en', 'es'];

  /// «es» o «en».
  final String code;

  String _t(String es, String en) => code == 'es' ? es : en;

  // Inicio.
  String get tagline => _t('El tiempo en píxeles', 'The weather in pixels');
  String get noData => _t('Sin datos', 'No data');
  String get loading => _t('Cargando', 'Loading');
  String sceneLabel(LandKind kind) => switch (kind) {
    LandKind.cove => _t(
      'Paisaje pixelado de una cala con faro',
      'Pixel art landscape of a cove with a lighthouse',
    ),
    LandKind.city => _t(
      'Paisaje pixelado de una ciudad junto al agua',
      'Pixel art landscape of a city by the water',
    ),
    LandKind.mountain => _t(
      'Paisaje pixelado de una montaña con un lago',
      'Pixel art landscape of a mountain with a lake',
    ),
    LandKind.country => _t(
      'Paisaje pixelado de un pueblo en el campo',
      'Pixel art landscape of a village in the countryside',
    ),
    LandKind.desert => _t(
      'Paisaje pixelado de un oasis en el desierto',
      'Pixel art landscape of a desert oasis',
    ),
    LandKind.jungle => _t(
      'Paisaje pixelado de un río en la selva',
      'Pixel art landscape of a rainforest river',
    ),
    LandKind.north => _t(
      'Paisaje pixelado de un fiordo del norte',
      'Pixel art landscape of a northern fjord',
    ),
    LandKind.tropic => _t(
      'Paisaje pixelado de una playa con palmeras',
      'Pixel art landscape of a beach with palm trees',
    ),
    LandKind.savanna => _t(
      'Paisaje pixelado de la sabana con acacias',
      'Pixel art landscape of the savanna with acacias',
    ),
    LandKind.rice => _t(
      'Paisaje pixelado de unos arrozales en terrazas',
      'Pixel art landscape of terraced rice fields',
    ),
    LandKind.vineyard => _t(
      'Paisaje pixelado de viñedos y olivos',
      'Pixel art landscape of vineyards and olive trees',
    ),
    LandKind.forest => _t(
      'Paisaje pixelado de un bosque junto a un lago',
      'Pixel art landscape of a forest by a lake',
    ),
    LandKind.atlantic => _t(
      'Paisaje pixelado de la costa atlántica',
      'Pixel art landscape of the Atlantic coast',
    ),
    LandKind.steppe => _t(
      'Paisaje pixelado de la estepa con yurtas',
      'Pixel art landscape of the steppe with yurts',
    ),
    LandKind.plateau => _t(
      'Paisaje pixelado del altiplano',
      'Pixel art landscape of the high plateau',
    ),
    LandKind.canals => _t(
      'Paisaje pixelado de canales con un molino',
      'Pixel art landscape of canals with a windmill',
    ),
    LandKind.ice => _t(
      'Paisaje pixelado de una costa helada',
      'Pixel art landscape of a frozen coast',
    ),
  };
  String get search => _t('Buscar', 'Search');
  String get searchLabel =>
      _t('Buscar o cambiar de ciudad', 'Search or change city');
  String get sound => _t('Sonido de la cala', 'Sound of the cove');
  String get stop => _t('Parar', 'Stop');
  String get playDay => _t('Ver el día', 'Play the day');
  String get now => _t('Ahora', 'Now');
  String get today => _t('Hoy', 'Today');
  String get yesterday => _t('Ayer', 'Yesterday');
  String get hourOfDay => _t('Hora del día', 'Time of day');
  String get retry => _t('Reintentar', 'Try again');

  /// Para TalkBack: «menos 3 grados».
  String degrees(int t) {
    final one = t.abs() == 1;
    return '${t < 0 ? _t('menos ', 'minus ') : ''}${t.abs()} '
        '${_t(one ? 'grado' : 'grados', one ? 'degree' : 'degrees')}';
  }

  /// Para TalkBack.
  String hours(int h) => _t(h == 1 ? '1 hora' : '$h horas', '${_two(h)}:00');
  String maxMin(int max, int min) =>
      _t('máxima $max, mínima $min', 'high $max, low $min');

  // Datos del tiempo.
  String get feelsLike => _t('Sensación', 'Feels like');
  String get rain => _t('Lluvia', 'Rain');
  String get lightRain => _t('Lluvia suave', 'Light rain');
  String get heavyRain => _t('Lluvia fuerte', 'Heavy rain');
  String get showers => _t('Lluvia a ratos', 'Rain at times');
  String get wind => _t('Viento', 'Wind');
  String get amount => _t('Cantidad', 'Rainfall');
  String get gusts => _t('Rachas', 'Gusts');
  String get humidity => _t('Humedad', 'Humidity');
  String get sunrise => _t('Amanece', 'Sunrise');
  String get sunset => _t('Anochece', 'Sunset');
  String get sunAllDay => _t('Sol todo el día', 'Sun all day');
  String get polarNight => _t('Noche polar', 'Polar night');
  String get percent => _t(' %', '%');
  String decimal(double v, [int places = 1]) =>
      v.toStringAsFixed(places).replaceAll('.', _t(',', '.'));
  String uvLevel(int uv) => switch (uv) {
    <= 2 => _t('bajo', 'low'),
    <= 5 => _t('moderado', 'moderate'),
    <= 7 => _t('alto', 'high'),
    <= 10 => _t('muy alto', 'very high'),
    _ => _t('extremo', 'extreme'),
  };

  // Grupos de datos.
  String get weatherGroup => _t('Tiempo', 'Weather');
  String get skyGroup => _t('Sol y luna', 'Sun and moon');
  String get seaGroup => _t('Mar', 'Sea');
  String get visibility => _t('Visibilidad', 'Visibility');
  String get clouds => _t('Nubes', 'Clouds');
  String get ground => _t('Suelo', 'Ground');
  String groundIs(Ground g) => switch (g) {
    Ground.dry => _t('seco', 'dry'),
    Ground.wet => _t('mojado', 'wet'),
    Ground.dew => _t('rocío', 'dew'),
    Ground.frost => _t('escarcha', 'frost'),
    Ground.ice => _t('hielo', 'ice'),
    Ground.snow => _t('nieve', 'snow'),
  };
  String get sunHours => _t('Horas de sol', 'Sunshine');
  String get moon => _t('Luna', 'Moon');
  String moonChange(int quarter) => switch (quarter) {
    0 => _t('Luna nueva', 'New moon'),
    1 => _t('Cuarto creciente', 'First quarter'),
    2 => _t('Luna llena', 'Full moon'),
    _ => _t('Cuarto menguante', 'Last quarter'),
  };
  String get moonCalendar => _t('Calendario lunar', 'Moon calendar');
  String get moonNext => _t('Próximos cambios', 'Next changes');
  String get moonNote => _t(
    'Cada día, la luna de esa noche, aunque esté nublado. La hora es la de la ciudad.',
    'Each day shows that night\'s moon, even if it is cloudy. Times are local to the '
        'city.',
  );
  String get pressure => _t('Presión', 'Pressure');
  String get waves => _t('Olas', 'Waves');
  String get water => _t('Agua', 'Water');
  String get newMoon => _t('nueva', 'new');
  String get fullMoon => _t('llena', 'full');
  String moonGrows(bool grows) =>
      grows ? _t('crece', 'waxing') : _t('mengua', 'waning');

  /// De dónde viene el viento, en octavos de vuelta desde el norte.
  String windFrom(int octant) => code == 'es'
      ? 'del ${const ['norte', 'noreste', 'este', 'sureste', 'sur', 'suroeste', 'oeste', 'noroeste'][octant]}'
      : 'from the ${const ['north', 'northeast', 'east', 'southeast', 'south', 'southwest', 'west', 'northwest'][octant]}';
  String get air => _t('Aire', 'Air');
  String get airQuality => _t('Calidad', 'Quality');
  String airLevel(int band) => switch (band) {
    0 => _t('bueno', 'good'),
    1 => _t('aceptable', 'fair'),
    2 => _t('regular', 'moderate'),
    3 => _t('malo', 'poor'),
    4 => _t('muy malo', 'very poor'),
    _ => _t('pésimo', 'awful'),
  };
  String get pollen => _t('Polen', 'Pollen');
  String pollenLevel(int level) => switch (level) {
    0 => _t('nada', 'none'),
    1 => _t('bajo', 'low'),
    2 => _t('moderado', 'moderate'),
    _ => _t('alto', 'high'),
  };
  String plant(Pollen p) => switch (p) {
    Pollen.alder => _t('aliso', 'alder'),
    Pollen.birch => _t('abedul', 'birch'),
    Pollen.grass => _t('gramíneas', 'grass'),
    Pollen.mugwort => _t('artemisa', 'mugwort'),
    Pollen.olive => _t('olivo', 'olive'),
    Pollen.ragweed => _t('ambrosía', 'ragweed'),
  };

  /// «Polen de olivo alto».
  String pollenToday(Pollen p, int level) => _t(
    'Polen de ${plant(p)} ${pollenLevel(level)}',
    '${pollenLevel(level)[0].toUpperCase()}${pollenLevel(level).substring(1)} '
        '${plant(p)} pollen',
  );

  // Fiestas.
  String feastName(Feast feast) => switch (feast) {
    Feast.christmas => _t('Navidad', 'Christmas'),
    Feast.newYearEve => _t('Nochevieja', "New Year's Eve"),
    Feast.newYear => _t('Año Nuevo', "New Year's Day"),
    Feast.kings => _t('Reyes Magos', 'Three Kings'),
    Feast.timkat => 'Timkat',
    Feast.lunarNewYear => _t('Año Nuevo lunar', 'Lunar New Year'),
    Feast.setsubun => 'Setsubun',
    Feast.valentine => _t('San Valentín', "Valentine's Day"),
    Feast.carnival => _t('Carnaval', 'Carnival'),
    Feast.ramadan => _t('Ramadán', 'Ramadan'),
    Feast.eidFitr => 'Eid al-Fitr',
    Feast.eidAdha => 'Eid al-Adha',
    Feast.hinamatsuri => 'Hinamatsuri',
    Feast.stPatrick => _t('San Patricio', "St Patrick's Day"),
    Feast.nowruz => 'Nowruz',
    Feast.holi => 'Holi',
    Feast.easter => _t('Pascua', 'Easter'),
    Feast.songkran => 'Songkran',
    Feast.passover => _t('Pésaj', 'Passover'),
    Feast.childrensDay => _t('Día de los Niños', "Children's Day"),
    Feast.buddha => _t('Nacimiento de Buda', "Buddha's Birthday"),
    Feast.vesak => 'Vesak',
    Feast.dragonBoat => _t('Barcos dragón', 'Dragon Boat Festival'),
    Feast.sanJuan => _t('San Juan', "St John's Eve"),
    Feast.midsummer => _t('Solsticio de verano', 'Midsummer'),
    Feast.intiRaymi => 'Inti Raymi',
    Feast.independence => _t('4 de Julio', 'Fourth of July'),
    Feast.tanabata => 'Tanabata',
    Feast.carmen => _t('Virgen del Carmen', 'Our Lady of Mount Carmel'),
    Feast.pachamama => _t('Día de la Pachamama', 'Pachamama Day'),
    Feast.catDay => _t('Día del Gato', 'Cat Day'),
    Feast.perseids => _t('Noche de Perseidas', 'Perseids night'),
    Feast.obon => 'Obon',
    Feast.ganesh => 'Ganesh Chaturthi',
    Feast.ethiopianNewYear => 'Enkutatash',
    Feast.meskel => 'Meskel',
    Feast.midAutumn => _t('Fiesta de la Luna', 'Mid-Autumn Festival'),
    Feast.chuseok => 'Chuseok',
    Feast.roshHashana => _t('Rosh Hashaná', 'Rosh Hashanah'),
    Feast.diwali => 'Diwali',
    Feast.halloween => 'Halloween',
    Feast.dayOfTheDead => _t('Día de Muertos', 'Day of the Dead'),
    Feast.loyKrathong => 'Loy Krathong',
    Feast.thanksgiving => _t('Acción de Gracias', 'Thanksgiving'),
    Feast.saintLucy => _t('Santa Lucía', "Saint Lucy's Day"),
    Feast.hanukkah => _t('Janucá', 'Hanukkah'),
    Feast.sankranti => 'Makar Sankranti',
    Feast.lanternFestival => _t('Fiesta de los Faroles', 'Lantern Festival'),
    Feast.bookDay => _t('Día del Libro', 'World Book Day'),
    Feast.walpurgis => _t('Noche de Walpurgis', 'Walpurgis Night'),
    Feast.oceansDay => _t('Día de los Océanos', 'World Oceans Day'),
    Feast.canadaDay => _t('Día de Canadá', 'Canada Day'),
    Feast.bastille => _t('14 de Julio', 'Bastille Day'),
    Feast.mexico => _t('Independencia de México', 'Mexican Independence Day'),
    Feast.bonfireNight => 'Bonfire Night',
    Feast.saintMartin => _t('San Martín', "St Martin's Day"),
    Feast.littleCandles => _t('Día de las Velitas', 'Little Candles Day'),
    Feast.geminids => _t('Noche de Gemínidas', 'Geminids night'),
    Feast.spring => _t('Primavera', 'Spring'),
    Feast.summer => _t('Verano', 'Summer'),
    Feast.autumn => _t('Otoño', 'Autumn'),
    Feast.winter => _t('Invierno', 'Winter'),
  };

  /// La fiesta del día. De las estaciones solo se anuncia el comienzo.
  String? feastLine(FeastDay f) => switch (f.feast) {
    final feast when feast.isSeason =>
      f.day > 1
          ? null
          : _t(
              'Empieza ${feast == Feast.spring ? 'la' : 'el'} '
                  '${feastName(feast).toLowerCase()}',
              '${feastName(feast)} begins',
            ),
    final feast => feastName(feast),
  };

  // Cielos.
  String get clear => _t('Despejado', 'Clear');
  String get partly => _t('Nubes y claros', 'Partly cloudy');
  String get cloudy => _t('Cubierto', 'Overcast');
  String get fog => _t('Niebla', 'Fog');
  String get snow => _t('Nieve', 'Snow');
  String get storm => _t('Tormenta', 'Thunderstorm');

  // Frase de lluvia. Las horas son las del reloj, de 0 a 23.
  String _at(int h) => _t(h == 1 ? 'la 1' : 'las $h', '${_two(h)}:00');
  String possible(String sky) =>
      _t('Posible ${sky.toLowerCase()}', 'Possible ${sky.toLowerCase()}');
  String get restOfDay => _t('el resto del día', 'for the rest of the day');
  String get allDay => _t('todo el día', 'all day');
  String since(int h) => _t('desde ${_at(h)}', 'from ${_at(h)}');
  String until(int h) => _t('hasta ${_at(h)}', 'until ${_at(h)}');
  String around(int h) => _t('hacia ${_at(h)}', 'around ${_at(h)}');
  String between(int a, int b) =>
      _t('de $a a $b', 'from ${_at(a)} to ${_at(b)}');
  String get and => _t(' y ', ' and ');
  String get along => _t(', con', ', with');
  String get atTimes => _t('a ratos', 'at times');
  String get onAndOff => _t('intermitente', 'on and off');
  String mightRain(int chance) =>
      _t('Podría llover (hasta $chance %)', 'It might rain (up to $chance%)');
  String get dryDay => _t('Sin lluvia', 'No rain');
  String get noRain => _t('Sin lluvia prevista', 'No rain expected');

  // Fechas.
  static const _daysEs = [
    'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo', //
  ];
  static const _daysEn = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', //
    'Sunday',
  ];
  static const _monthsEs = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', //
    'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];
  static const _monthsEn = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', //
    'September', 'October', 'November', 'December',
  ];

  String weekday(DateTime d) =>
      _t(_daysEs[d.weekday - 1], _daysEn[d.weekday - 1]);

  /// «Vie», para los botones de los días.
  String shortWeekday(DateTime d) => _capital(weekday(d)).substring(0, 3);

  /// «Sábado 26 de diciembre».
  String longDate(DateTime d) => _t(
    '${_capital(weekday(d))} ${d.day} de ${_monthsEs[d.month - 1]}',
    '${weekday(d)}, ${_monthsEn[d.month - 1]} ${d.day}',
  );

  /// «a las 11:40», o «el lunes 21 a las 11:40» si no es de hoy.
  String _when(DateTime t, bool today) {
    final clock = '${_two(t.hour)}:${_two(t.minute)}';
    final at = _t('a ${t.hour == 1 ? 'la' : 'las'} $clock', 'at $clock');
    return today ? at : '${_t('el', 'on')} ${weekday(t)} ${t.day} $at';
  }

  String get updating => _t('Actualizando', 'Updating');
  String get pullMore => _t('Tira para actualizar', 'Pull to update');
  String get pullRelease => _t('Suelta para actualizar', 'Release to update');
  String updated(DateTime t, {required bool today}) =>
      '${_t('Actualizado', 'Updated')} ${_when(t, today)}';
  String dataFrom(DateTime t, {required bool today}) => _t(
    today
        ? 'Datos de ${_when(t, true).substring(2)}'
        : 'Datos d${_when(t, false)}',
    'Data from ${_when(t, today).substring(3)}',
  );

  // Fallos.
  String get offline => _t('Sin conexión', 'No connection');
  String get timeout =>
      _t('El servicio tarda demasiado', 'The service is taking too long');
  String get limited => _t(
    'El servicio está saturado. Prueba dentro de una hora',
    'The service is busy. Try again in an hour',
  );
  String get serviceDown => _t(
    'El servicio del tiempo no responde bien',
    'The weather service is not responding properly',
  );
  String get noPermission => _t(
    'Sin permiso de ubicación. Busca tu ciudad.',
    'No location permission. Search for your city.',
  );
  String get locationOff => _t(
    'La ubicación del móvil está apagada.',
    'Location is turned off on this phone.',
  );
  String get locationNotFound => _t(
    'No encuentro tu ubicación. Prueba otra vez o busca tu ciudad.',
    'Your location could not be found. Try again or search for your city.',
  );
  String get cannotLoad =>
      _t('No he podido cargar el tiempo.', 'The weather could not be loaded.');

  // Ciudades.
  String get myLocation => _t('Mi ubicación', 'My location');
  String get welcomeTitle =>
      _t('El tiempo de tu ciudad', 'Your city\'s weather');
  String get welcomeText => _t(
    'El paisaje cambia con la hora y el cielo. Basta tu ubicación o una '
        'ciudad.',
    'The landscape changes with the time and the sky. All it needs is your '
        'location or a city.',
  );
  String get searchCity => _t('Buscar ciudad', 'Search for a city');
  String get featuresTitle => _t('Qué hace Cala', 'What Cala does');
  String get featureHours => _t('Hora a hora', 'Hour by hour');
  String get featureHoursText => _t(
    'Desliza el dedo por las horas y verás cambiar el cielo. Y siete días.',
    'Slide across the hours and watch the sky change. Plus seven days.',
  );
  String get featureAlerts => _t('Avisos del tiempo', 'Weather alerts');
  String get featureAlertsText => _t(
    'Si los enciendes, te avisa de lluvia, tormentas, calor o heladas, y te resume el día.',
    'Turn them on to hear about rain, storms, heat or frost, and get a daily summary.',
  );
  String get featureLands =>
      _t('Un paisaje para cada lugar', 'A landscape for every place');
  String get featureLandsText => _t(
    'Ciudad, montaña, desierto, selva… y siempre el gato.',
    'City, mountains, desert, jungle… and always the cat.',
  );
  String get featureDiary => _t('Tu diario', 'Your diary');
  String get featureDiaryText => _t(
    'Marca cómo estás cada día y llena el año de píxeles.',
    'Mark how you feel each day and fill the year with pixels.',
  );
  String get featureWidgetsText => _t(
    'Para la pantalla de inicio: el tiempo, el reloj, el gato y el diario.',
    'For your home screen: the weather, the clock, the cat and the diary.',
  );

  /// La tarjeta que sale una vez, con la primera ciudad.
  String get tipTitle => _t('Y hay más', 'There is more');
  String tipText({required bool widgets}) => widgets
      ? _t(
          'Apunta cómo estás hoy o lleva a Cala a tu pantalla de inicio.',
          'Note how you feel today or put Cala on your home screen.',
        )
      : _t('Apunta cómo estás hoy.', 'Note how you feel today.');
  String get city => _t('Ciudad', 'City');
  String get yourCities => _t('Tus ciudades', 'Your cities');
  String get remove => _t('Quitar', 'Remove');
  String get undo => _t('Deshacer', 'Undo');
  String get close => _t('Cerrar', 'Close');
  String get searching => _t('Buscando', 'Searching');
  String removed(String name) => _t('Has quitado $name.', '$name removed.');
  String get cityNotFound =>
      _t('No encuentro esa ciudad.', 'That city could not be found.');
  String get canUseLocation =>
      _t('Puedes usar tu ubicación.', 'You can use your location.');
  String get cannotSearch => _t(
    'No he podido buscar. Prueba otra vez.',
    'The search did not work. Try again.',
  );
  String nothingSaved(String name) => _t(
    'No hay datos guardados de $name.',
    'There is no saved data for $name.',
  );

  /// [name] a `null`: la ubicación del móvil.
  String placesFull(int max, [String? name]) => _t(
    'Ya tienes $max ciudades. Quita una para añadir ${name ?? 'tu ubicación'}.',
    'You already have $max cities. Remove one to add ${name ?? 'your location'}.',
  );
  String get locating => _t('Buscando tu ubicación', 'Finding your location');
  String get useLocation => _t('Usar mi ubicación', 'Use my location');
  String get updateLocation =>
      _t('Actualizar mi ubicación', 'Update my location');
  String get openAppSettings =>
      _t('Abrir ajustes de la app', 'Open app settings');
  String get openLocationSettings =>
      _t('Abrir ajustes de ubicación', 'Open location settings');

  // Compartir y atribución.
  String get share => _t('Compartir', 'Share');
  String get shareSpot => _t('Compartir con ubicación', 'Share with location');
  String get cannotShare =>
      _t('No se ha podido compartir.', 'It could not be shared.');
  String credit(String source) => _t(
    'Datos de $source (CC BY 4.0), adaptados por Cala',
    'Data from $source (CC BY 4.0), adapted by Cala',
  );
  String get airCredit => _t(
    'Aire y polen: CAMS (Copernicus).',
    'Air and pollen: CAMS (Copernicus).',
  );
  String get seaCredit =>
      _t('Mar: Copernicus Marine.', 'Sea: Copernicus Marine.');
  String get seaTitle => _t('El mar', 'The sea');
  String get seaText => _t(
    'Las olas y la temperatura del agua son de Copernicus Marine '
        'y otros servicios, a través de Open-Meteo. Son '
        'orientativas: no sirven para navegar.',
    'Waves and water temperature come from Copernicus Marine '
        'and other services, via Open-Meteo. They are a rough guide: not '
        'suitable for navigation.',
  );
  String get airTitle => _t('El aire y el polen', 'Air and pollen');
  String get airText => _t(
    'Son de CAMS, el servicio de atmósfera de Copernicus, a través de '
        'Open-Meteo. El polen, solo en Europa y en temporada. Los niveles son '
        'orientativos.',
    'They come from CAMS, the Copernicus atmosphere service, via Open-Meteo. '
        'Pollen is only for Europe, in season. Levels are a rough guide.',
  );

  /// Propina voluntaria. En Google Play, sin la palabra «donación».
  String get coffee => _t('Un café\npara Cala', 'A coffee\nfor Cala');
  String get coffeeLabel => _t(
    'Un café para Cala: propina voluntaria por PayPal',
    'A coffee for Cala: voluntary tip through PayPal',
  );
  String get madeBy => _t('Hecho por $authorName', 'Made by $authorName');

  // Actualización, solo en la versión de GitHub.
  String version(String v) => _t('Versión $v', 'Version $v');
  String updateAvailable(String v) =>
      _t('Hay una versión nueva: $v', 'New version available: $v');
  String updateDownloading(String v, double? progress) =>
      '${_t('Descargando la', 'Downloading')} $v'
      '${progress == null ? '' : ': ${(progress * 100).floor()}$percent'}';
  String updateWaiting(String v) => _t(
    'La $v espera a que vuelva la conexión',
    '$v is waiting for a connection',
  );
  String updateReady(String v) =>
      _t('La $v está lista para instalar', '$v is ready to install');
  String get updateFailed => _t(
    'No se ha podido descargar la versión nueva.',
    'The new version could not be downloaded.',
  );
  String get updateNone => _t('Es la más nueva.', 'It is the latest one.');
  String get updateUnknown => _t(
    'No he podido mirar si hay otra más nueva.',
    'Could not check for a newer one.',
  );
  String get updateSearch => _t('Buscar actualizaciones', 'Check for updates');
  String get update => _t('Actualizar', 'Update');
  String get install => _t('Instalar', 'Install');
  String get goOn => _t('Continuar', 'Continue');
  String get followHere => _t('Seguir mi ubicación', 'Follow my location');
  String get followHereNote => _t(
    'Los widgets cambian solos de ciudad al moverte, también con Cala cerrada.',
    'Widgets switch city on their own as you move, even while Cala is closed.',
  );
  String get followHereTitle => _t(
    'Tu ubicación, con Cala cerrada',
    'Your location while Cala is closed',
  );

  /// Lo que Google Play obliga a decir antes de pedir el permiso.
  List<String> get followHereWhy => [
    _t(
      'Cala recoge datos de ubicación para que los widgets, el fondo de '
          'pantalla, la notificación y los avisos sean siempre de la ciudad '
          'donde estás, incluso cuando la aplicación está cerrada o no se usa.',
      'Cala collects location data so that widgets, the wallpaper, the '
          'notification and alerts always show the city you are in, even when '
          'the app is closed or not in use.',
    ),
    _t(
      'Por qué: con la app cerrada, un widget no sabe que has cambiado de '
          'ciudad y seguiría con el tiempo de la anterior. Por eso la mira '
          'cada hora, más o menos, y al cambiar de red.',
      'Why: while the app is closed, a widget cannot tell you have changed '
          'city and would keep showing the weather of the last one. So Cala '
          'checks about once an hour and when the network changes.',
    ),
    _t(
      'Tus datos son privados: Cala no tiene cuentas ni servidores. Solo '
          'guarda en este móvil el último sitio, redondeado, sin historial. '
          'No se vende ni se usa para anuncios.',
      'Your data is private: Cala has no accounts and no servers. It only '
          'keeps the last place, rounded, on this phone, with no history. It '
          'is never sold or used for ads.',
    ),
    _t(
      'Solo sale del móvil lo necesario: la posición redondeada, al servicio '
          'del tiempo, para la previsión; y sin redondear, al de mapas del '
          'móvil, para saber la ciudad.',
      'Only what is needed leaves the phone: the rounded position goes to the '
          'weather service, for the forecast; the unrounded one, to your '
          'phone\'s map service, to find the city.',
    ),
    _t(
      'Si sigues, Android te preguntará: elige «Permitir siempre». Puedes '
          'apagarlo aquí cuando quieras.',
      'If you continue, Android will ask: choose “Allow all the time”. You can '
          'turn it off here whenever you like.',
    ),
  ];
  String get followHereDenied => _t(
    'Falta el permiso. En los ajustes de la app, entra en «Permisos» y '
        '«Ubicación» y elige «Permitir siempre».',
    'Permission is missing. In the app settings, open “Permissions” and '
        '“Location” and choose “Allow all the time”.',
  );
  String get notNow => _t('Ahora no', 'Not now');
  String get updateCancelled => _t('Descarga cancelada', 'Download cancelled');
  String get cancel => _t('Cancelar', 'Cancel');
  String get updatePrivacy => _t(
    'Esta es la versión de GitHub: al usarla mira si hay otra más nueva, y '
        'GitHub recibe la dirección IP del móvil.',
    'This is the GitHub version: when you use it, it checks for a newer one, '
        'and GitHub receives your phone\'s IP address.',
  );

  // Unidades y ajustes.
  String get units => _t('Unidades', 'Units');
  String get settings => _t('Ajustes', 'Settings');
  String get general => 'General';
  String get look => _t('Aspecto', 'Look');
  String get notices => _t('Avisos', 'Notifications');
  String get lcd => _t('Pantalla LCD', 'LCD screen');
  String get lcdNote => _t(
    'Todo en un solo tono, para descansar la vista.',
    'Everything in a single tone, to rest your eyes.',
  );
  String get towns =>
      _t('Ciudades con fondo propio', 'Cities with their own scenery');
  String get townsNote => _t(
    'París, Tokio, Madrid y otras, con su perfil. Si lo apagas, sale el paisaje '
        'que toque según el lugar. También en los widgets.',
    'Paris, Tokyo, Madrid and others, with their skyline. Turn it off to get '
        'the scenery based on the place. In the widgets too.',
  );
  String get festive => _t('Fiestas y estaciones', 'Holidays and seasons');
  String get landscape => _t('Paisaje', 'Scenery');
  String get landscapeNote => _t(
    'Según el lugar, cambia con el clima, el mar, la altitud y la gente que '
        'vive allí. '
        'También en los widgets.',
    'Based on the place, it changes with the climate, the sea, the altitude '
        'and how many '
        'people live there. In the widgets too.',
  );
  String landscapeName(LandscapeChoice c) => switch (c) {
    LandscapeChoice.auto => _t('Según el lugar', 'Based on the place'),
    LandscapeChoice.cove => _t('Cala', 'Cove'),
    LandscapeChoice.city => _t('Ciudad', 'City'),
    LandscapeChoice.mountain => _t('Montaña', 'Mountains'),
    LandscapeChoice.country => _t('Campo', 'Countryside'),
    LandscapeChoice.desert => _t('Desierto', 'Desert'),
    LandscapeChoice.jungle => _t('Selva', 'Rainforest'),
    LandscapeChoice.north => _t('Norte', 'Far north'),
    LandscapeChoice.tropic => _t('Trópico', 'Tropics'),
    LandscapeChoice.savanna => _t('Sabana', 'Savanna'),
    LandscapeChoice.rice => _t('Arrozales', 'Rice fields'),
    LandscapeChoice.ice => _t('Hielo', 'Polar ice'),
    LandscapeChoice.vineyard => _t('Viñedo', 'Vineyard'),
    LandscapeChoice.forest => _t('Bosque', 'Forest'),
    LandscapeChoice.atlantic => _t('Atlántico', 'Atlantic'),
    LandscapeChoice.steppe => _t('Estepa', 'Steppe'),
    LandscapeChoice.plateau => _t('Altiplano', 'High plateau'),
    LandscapeChoice.canals => _t('Canales', 'Canals'),
  };
  String get weatherNotice =>
      _t('El tiempo en una notificación', 'Weather in a notification');
  String get weatherNoticeNote => _t(
    'Los grados y el cielo de ahora, siempre a mano y sin sonido.',
    'The temperature and sky right now, always at hand and silent.',
  );
  String get weatherAlerts => _t('Avisos del tiempo', 'Weather alerts');
  String get weatherAlertsNote => _t(
    'Lluvia, tormenta, nieve, viento, calor, heladas y cambios grandes, en la '
        'última ciudad que hayas mirado.',
    'Rain, storms, snow, wind, heat, frost and big changes, for the last city '
        'you viewed.',
  );
  String get alertsDaily => _t('Resumen del día', 'Daily summary');
  String get alertsDailyNote => _t(
    'Por la mañana, el tiempo de hoy; por la noche, el de mañana. Android puede '
        'retrasarlos.',
    'Today\'s weather in the morning and tomorrow\'s in the evening. Android '
        'may delay them.',
  );
  String get alertsAir =>
      _t('Aire malo, sol fuerte y polen', 'Poor air, strong sun and pollen');
  String get alertsFrom => _t('Avisar desde las', 'Notify from');
  String get alertsTo => _t('Hasta las', 'Until');
  String clock(int h) => '$h h';

  /// «Hoy en Valencia, de 7° a 21°».
  String dailyTitle(Daily which, String? city, int min, int max) {
    final day = which == Daily.today
        ? _t('Hoy', 'Today')
        : _t('Mañana', 'Tomorrow');
    final where = city == null ? day : _t('$day en $city', '$day in $city');
    return _t('$where, de $min° a $max°', '$where, $min° to $max°');
  }

  String airIndex(int index, String level) =>
      _t('índice $index, $level', 'index $index, $level');
  String newsTitle(NewsKind kind, String? city) {
    final what = switch (kind) {
      NewsKind.storm => _t('Viene tormenta', 'Storm coming'),
      NewsKind.snow => _t('Viene nieve', 'Snow coming'),
      NewsKind.gale => _t('Viene viento fuerte', 'Strong wind coming'),
      NewsKind.heat => _t('Viene mucho calor', 'Very hot weather coming'),
      NewsKind.frost => _t('Viene una helada', 'Frost coming'),
      NewsKind.air => _t('Aire muy malo', 'Very poor air'),
      NewsKind.uv => _t('Sol muy fuerte', 'Very strong sun'),
      NewsKind.pollen => _t('Polen alto', 'High pollen'),
      NewsKind.colder => _t('Mañana refresca', 'Cooler tomorrow'),
      NewsKind.warmer => _t('Mañana sube la temperatura', 'Warmer tomorrow'),
      NewsKind.sun => _t('Mañana sale el sol', 'Sunny tomorrow'),
    };
    return city == null ? what : _t('$what en $city', '$what in $city');
  }

  /// Hoy o mañana, hacia qué hora y, si lo hay, cuánto: «37 °C» o «72 km/h».
  String newsWhen(int h, {required bool today, String? amount}) {
    final day = today ? _t('Hoy', 'Today') : _t('Mañana', 'Tomorrow');
    final more = amount == null ? '' : ': $amount';
    return '$day, ${around(h)}$more.';
  }

  /// [change] son los grados de más o de menos que hoy; si son pocos, no se dicen.
  String newsMax(String max, int change) => switch (change) {
    <= -3 => _t(
      'Máxima de $max, ${-change}° menos que hoy.',
      'High of $max, ${-change}° lower than today.',
    ),
    >= 3 => _t(
      'Máxima de $max, $change° más que hoy.',
      'High of $max, $change° higher than today.',
    ),
    _ => _t('Máxima de $max.', 'High of $max.'),
  };
  String get gustsOf => _t('rachas de ', 'gusts of ');

  // Ahorro de batería.
  String get battery => _t('Ahorro de batería', 'Battery saver');
  String get batteryNote => _t(
    'El ahorro de batería del móvil está encendido: los widgets, el fondo y '
        'los avisos pueden ir con retraso hasta que lo apagues.',
    'Your phone\'s battery saver is on: widgets, the wallpaper and alerts may '
        'run late until you turn it off.',
  );
  String get wallpaperSaving => _t(
    'El ahorro de batería del móvil está encendido: el fondo se queda quieto '
        'hasta que lo apagues.',
    'Your phone\'s battery saver is on: the wallpaper stays still until you '
        'turn it off.',
  );
  String get openSaver => _t('Apagar el ahorro', 'Turn off battery saver');
  String get alertsDenied => _t(
    'Android no deja que Cala avise. Permite sus notificaciones en los ajustes '
        'del móvil.',
    'Android is not letting Cala notify you. Allow its notifications in your '
        'phone\'s settings.',
  );

  /// [city] es `null` si no se sabe dónde está el móvil.
  String rainAlert(String sky, String? city) => city == null
      ? _t('$sky donde estás', '$sky where you are')
      : _t('$sky en $city', '$sky in $city');
  String rainAlertStart(int h) =>
      _t('Empieza hacia ${_at(h)}.', 'Starting around ${_at(h)}.');

  // Diario.
  String get diary => _t('Diario', 'Diary');
  String get diaryAsk =>
      _t('Diario: ¿cómo estás hoy?', 'Diary: how are you today?');
  String diaryToday(String mood) =>
      _t('Diario: hoy, ${mood.toLowerCase()}', 'Diary: ${mood.toLowerCase()}');
  String get howAreYou => _t('¿Cómo estás hoy?', 'How are you today?');
  String mood(Mood m) => switch (m) {
    Mood.great => _t('Genial', 'Great'),
    Mood.good => _t('Bien', 'Good'),
    Mood.okay => _t('Normal', 'Okay'),
    Mood.low => _t('Flojo', 'Low'),
    Mood.bad => _t('Mal', 'Bad'),
  };
  String get diaryLine =>
      _t('Una línea sobre hoy, si quieres', 'A line about today, if you like');
  String get diaryNote => _t(
    'Marca un color al día. Cala guarda también el tiempo que hace en ese '
        'momento.',
    'Mark one color a day. Cala also keeps the weather at that moment.',
  );
  String get diaryOnlyHere => _t(
    'Se queda solo en este móvil: si desinstalas la app, se pierde.',
    'It stays only on this phone: if you uninstall the app, it is lost.',
  );

  // El diario en un archivo.
  String get fileTitle => _t('Llevar el diario', 'Move your diary');
  String get fileText => _t(
    'Guárdalo en un archivo y tráelo en otro móvil o en la Cala de Google '
        'Play. Lleva lo que has escrito: guárdalo en un sitio tuyo. Al traerlo '
        'solo se añaden los días que falten.',
    'Save it to a file and bring it back on another phone or in the Google '
        'Play version of Cala. It includes what you wrote, so keep it somewhere '
        'private. Bringing it back only adds missing days.',
  );
  String get fileSave => _t('Guardar archivo', 'Save file');
  String get fileOpen => _t('Traer archivo', 'Bring file');
  String fileSaved(int n) =>
      _t('Guardado: ${daysMarked(n)}.', 'Saved: ${daysMarked(n)}.');
  String fileAdded(int n) => switch (n) {
    0 => _t(
      'Este móvil ya tenía todos los días del archivo.',
      'This phone already had every day in the file.',
    ),
    1 => _t('Se ha añadido 1 día.', '1 day added.'),
    _ => _t('Se han añadido $n días.', '$n days added.'),
  };
  String get fileUnreadable => _t(
    'Ese archivo no es un diario de Cala.',
    'That file is not a Cala diary.',
  );
  String get fileFailed => _t(
    'No se ha podido. Prueba con otra carpeta.',
    'It did not work. Try another folder.',
  );

  // Copia del diario en Google Drive.
  String get driveCall => _t(
    'Tu diario solo está en este móvil',
    'Your diary is only on this phone',
  );
  String get driveCallText => _t(
    'Si lo pierdes o desinstalas la app, se borra. Guárdalo en tu Google Drive.',
    'If you lose it or uninstall the app, it is gone. Save it to your Google '
        'Drive.',
  );
  String get driveTitle => _t('Copia del diario', 'Diary backup');
  String get driveOpen => _t('Ver la copia', 'View backup');
  String get driveOff => _t('Sin conectar', 'Not connected');
  String get driveNone =>
      _t('Conectado. Aún no hay ninguna copia.', 'Connected. No backup yet.');

  /// «25 de diciembre a las 14:30 · 23 días apuntados».
  String driveCopy(DateTime t, int days) => _t(
    '${t.day} de ${_monthsEs[t.month - 1]} ${_at2(t)} · ${daysMarked(days)}',
    '${_monthsEn[t.month - 1]} ${t.day} ${_at2(t)} · ${daysMarked(days)}',
  );
  String _at2(DateTime t) => _t(
    'a ${t.hour == 1 ? 'la' : 'las'} ${_two(t.hour)}:${_two(t.minute)}',
    'at ${_two(t.hour)}:${_two(t.minute)}',
  );
  String get driveIntro => _t(
    'Guarda tu diario en tu propio Google Drive y recupéralo si cambias de '
        'móvil o desinstalas la app.',
    'Save your diary to your own Google Drive and get it back if you change '
        'phones or uninstall the app.',
  );
  String get driveWelcome => _t(
    'Opcional: guarda tu diario o recupera el que tenías.',
    'Optional: save your diary or get your old one back.',
  );
  String get driveConnect =>
      _t('Conectar con Google Drive', 'Connect to Google Drive');
  String get driveSave => _t('Guardar ahora', 'Back up now');
  String get driveRestore => _t('Restaurar', 'Restore');
  String get driveAuto => _t('Copia automática', 'Automatic backup');
  String get driveDisconnect => _t('Desconectar', 'Disconnect');
  String get driveDelete => _t('Borrar la copia', 'Delete the backup');
  String get driveDeleteSure =>
      _t('¿Borrarla de Drive?', 'Delete it from Drive?');
  String driveMissing(int n) => _t(
    n == 1
        ? 'La copia tiene 1 día que no está en este móvil.'
        : 'La copia tiene $n días que no están en este móvil.',
    n == 1
        ? 'The backup has 1 day that is not on this phone.'
        : 'The backup has $n days that are not on this phone.',
  );
  String driveRestored(int n) => switch (n) {
    0 => _t(
      'Este móvil ya tenía todos los días de la copia.',
      'This phone already had every day in the backup.',
    ),
    1 => _t('Ha vuelto 1 día.', '1 day restored.'),
    _ => _t('Han vuelto $n días.', '$n days restored.'),
  };
  String driveDoing(BackupJob job) => switch (job) {
    BackupJob.connect => _t('Conectando…', 'Connecting…'),
    BackupJob.save => _t('Guardando…', 'Backing up…'),
    BackupJob.restore => _t('Restaurando…', 'Restoring…'),
    BackupJob.delete => _t('Borrando…', 'Deleting…'),
  };
  String driveProblem(BackupProblem p) => switch (p) {
    BackupProblem.cancelled => _t('Cancelado.', 'Cancelled.'),
    BackupProblem.denied => _t(
      'Google no ha dado permiso. Toca «Guardar ahora» o vuelve a conectar.',
      'Google did not grant permission. Tap “Back up now” or connect again.',
    ),
    BackupProblem.offline => _t(
      'Sin conexión. Se volverá a intentar al abrir la app.',
      'No connection. It will try again when you open the app.',
    ),
    BackupProblem.full => _t(
      'No queda espacio en tu Google Drive.',
      'Your Google Drive is full.',
    ),
    BackupProblem.newer => _t(
      'La copia es de una versión más nueva de Cala. Actualiza la app.',
      'The backup comes from a newer version of Cala. Update the app.',
    ),
    BackupProblem.unreadable => _t(
      'La copia de Drive está dañada y no se ha tocado. Puedes borrarla y '
          'guardar otra.',
      'The backup in Drive is damaged and was left untouched. You can delete '
          'it and save a new one.',
    ),
    BackupProblem.gone => _t(
      'La copia ya no está en Drive. «Guardar ahora» crea otra.',
      'The backup is no longer in Drive. “Back up now” creates a new one.',
    ),
    BackupProblem.notSaved => diaryNotSaved,
    BackupProblem.failed => _t(
      'Google Drive no ha respondido bien. Prueba más tarde.',
      'Google Drive did not respond properly. Try again later.',
    ),
  };
  String get driveNote => _t(
    'La automática copia el diario poco después de cada cambio, con la app '
        'abierta. Restaurar solo añade los días que falten: lo que hay en este '
        'móvil no cambia. Borrar el diario no borra la copia.',
    'Automatic backup saves the diary shortly after each change, while the app '
        'is open. Restoring only adds missing days: what is on this phone does '
        'not change. Deleting the diary does not delete the backup.',
  );
  String get driveShort => _t(
    'Solo si la conectas, en tu Google Drive',
    'Only if you connect it, in your Google Drive',
  );
  String get drivePrivacy => _t(
    'Si conectas Google Drive, tu diario se guarda en una carpeta oculta de tu '
        'cuenta, que solo usa Cala: cómo estabas, lo que escribiste y el tiempo '
        'de cada día, sin la ciudad. Cala no ve tus otros archivos, tu nombre '
        'ni tu correo, y nadie más recibe la copia. Se borra con «Borrar la '
        'copia». El permiso se puede quitar en los ajustes de tu cuenta de '
        'Google.',
    'If you connect Google Drive, your diary is saved in a hidden folder of '
        'your account that only Cala uses: how you felt, what you wrote and the '
        'weather each day, without the city. Cala cannot see your other files, '
        'your name or your email, and nobody else receives the backup. Delete '
        'it with “Delete the backup”. You can remove the permission in your '
        'Google Account settings.',
  );
  String get diaryNotSaved => _t(
    'No se ha podido guardar. Mira si queda espacio en el móvil.',
    'It could not be saved. Check that your phone has free space.',
  );
  String get monthWord => _t('Mes', 'Month');
  String get year => _t('Año', 'Year');
  String get yearShare => _t('Compartir el año', 'Share the year');
  String get yearBefore => _t('Año anterior', 'Previous year');
  String get yearAfter => _t('Año siguiente', 'Next year');
  String get weekLetters => _t('LMXJVSD', 'MTWTFSS');
  String shortMonth(DateTime d) => _t(
    _capital(_monthsEs[d.month - 1]).substring(0, 3),
    _monthsEn[d.month - 1].substring(0, 3),
  );
  String daysMarked(int n) => _t(
    n == 1 ? '1 día apuntado' : '$n días apuntados',
    n == 1 ? '1 day marked' : '$n days marked',
  );
  String get diaryShare => _t('Compartir el mes', 'Share the month');
  String get diaryClear => _t('Borrar el diario', 'Delete the diary');
  String get diaryClearSure => _t('¿Borrarlo todo?', 'Delete everything?');
  String get monthBefore => _t('Mes anterior', 'Previous month');
  String get monthAfter => _t('Mes siguiente', 'Next month');

  /// «Diciembre de 2026».
  String month(DateTime d) => _t(
    '${_capital(_monthsEs[d.month - 1])} de ${d.year}',
    '${_monthsEn[d.month - 1]} ${d.year}',
  );
  String get soundNote => _t(
    'Suena con la app abierta, al volumen multimedia.',
    'It plays while the app is open, at the media volume.',
  );
  String get shareNote => _t(
    'La imagen dirá la ciudad donde está el móvil.',
    'The image will name the city your phone is in.',
  );
  String get festiveNote => _t(
    'Adornan el paisaje según el país que mires.',
    'They decorate the scenery, based on the country you are viewing.',
  );
  String get temperature => _t('Temperatura', 'Temperature');
  String get unitsNote => _t(
    'También cambian en los widgets y al compartir.',
    'They also change in the widgets and when you share.',
  );

  // Fondo de pantalla.
  String get wallpaper => _t('Fondo de pantalla', 'Wallpaper');
  String get wallpaperLive => _t('Que cambie solo', 'One that changes');
  String get wallpaperLiveText => _t(
    'Cada hora, con la luz y el tiempo que haga en la ciudad que mires en Cala. '
        'Lo que ves es un día de muestra, a cámara rápida.',
    'Every hour, with the light and weather of the city you view in Cala. '
        'What you see is a sample day, sped up.',
  );
  String get wallpaperLinked =>
      _t('Con la hora y el tiempo reales', 'With the real time and weather');
  String get wallpaperMoving => _t('Animado', 'Moving');
  String get wallpaperQuiet => _t('Quieto', 'Still');
  String get wallpaperMovingText => _t(
    'Gasta algo más de batería. Se para cuando no lo ves y con el ahorro de batería.',
    'It uses a bit more battery. It stops when you cannot see it and in battery saver.',
  );
  String get wallpaperPreview => _t('Ver y poner', 'Preview and set');
  String get wallpaperBusy => _t('Preparando', 'Getting ready');
  String get wallpaperStill => _t('Uno a tu gusto', 'Make your own');
  String get wallpaperWhole => _t('Pantalla completa', 'Full screen');
  String get wallpaperPanel =>
      _t('Toca para volver a los controles', 'Tap to go back to the controls');
  String get wallpaperSwipe =>
      _t('Desliza para ver otros paisajes', 'Swipe to see other scenery');
  String get wallpaperWhere =>
      _t('¿En qué pantalla lo pongo?', 'Which screen should it go on?');
  String wallpaperSpot(WallpaperSpot s) => switch (s) {
    WallpaperSpot.home => _t('Inicio', 'Home'),
    WallpaperSpot.lock => _t('Bloqueo', 'Lock'),
    WallpaperSpot.both => _t('Los dos', 'Both'),
  };
  String get wallpaperHour => _t('Hora', 'Hour');
  String get wallpaperSky => _t('Tiempo', 'Weather');
  String get previous => _t('Anterior', 'Previous');
  String get next => _t('Siguiente', 'Next');
  String get wallpaperPeople => _t('Gente', 'People');
  String townSize(int size) => switch (size) {
    0 => _t('Aldea', 'Hamlet'),
    1 => _t('Pueblo', 'Village'),
    2 => _t('Ciudadela', 'Citadel'),
    3 => _t('Urbe', 'City'),
    _ => _t('Gran capital', 'Great capital'),
  };
  String get wallpaperSeason => _t('Estación', 'Season');
  String seasonName(Season s) => switch (s) {
    Season.spring => _t('Primavera', 'Spring'),
    Season.summer => _t('Verano', 'Summer'),
    Season.autumn => _t('Otoño', 'Autumn'),
    Season.winter => _t('Invierno', 'Winter'),
  };

  /// La luna en octavos: los pares son los cuartos.
  String moonEighth(int i) => i.isEven
      ? moonChange(i ~/ 2)
      : _t(
          const ['Creciente', 'Casi llena', 'Menguando', 'Menguante'][i ~/ 2],
          const [
            'Waxing crescent',
            'Waxing gibbous',
            'Waning gibbous',
            'Waning crescent',
          ][i ~/ 2],
        );
  String get wallpaperDecor => _t('Adornos', 'Decorations');
  String get wallpaperPlain => _t('Ninguno', 'None');
  String get wallpaperNow => _t('Como ahora', 'As it is now');
  String get wallpaperSet => _t('Poner de fondo', 'Set as wallpaper');
  String get wallpaperShare => _t('Guardar o enviar', 'Save or send');
  String get wallpaperDone => _t('Listo: ya está puesto.', 'Done: it is set.');
  String get wallpaperFailed => _t(
    'No se ha podido poner. Prueba con «Guardar o enviar».',
    'It could not be set. Try “Save or send”.',
  );
  String get wallpaperByHand => _t(
    'No he podido abrirlo. Elige «Cala» en los fondos animados, dentro de los '
        'ajustes del móvil.',
    'I could not open it. Choose “Cala” under live wallpapers in your phone\'s '
        'settings.',
  );

  // Añadir widgets.
  String get widgets => 'Widgets';
  String get add => _t('Añadir', 'Add');
  String get weatherWidget => _t('El tiempo', 'The weather');
  String get weatherWidgetText =>
      _t('Cambia de tamaño a tu gusto', 'Resize it as you like');
  String get clockWidget => _t('Con reloj', 'With clock');
  String get clockWidgetText =>
      _t('Hora, fecha y tiempo', 'Time, date and weather');
  String get catWidget => _t('Cala, el gato', 'Cala the cat');
  String get catWidgetText => _t('Tócalo y juega', 'Tap it and it plays');
  String get diaryWidget => _t('Diario', 'Diary');
  String get diaryWidgetText =>
      _t('Marca cómo estás y mira tu mes', 'Mark how you feel, see your month');
  String get addWidgetByHand => _t(
    'No he podido. Mantén pulsada la pantalla de inicio, toca «Widgets» y '
        'busca Cala.',
    'That did not work. Touch and hold the home screen, tap “Widgets” and '
        'look for Cala.',
  );

  String get widgetCity => _t('Cada uno, su ciudad', 'A city for each');
  String widgetCityText({required bool placed}) => placed
      ? _t(
          'Siguen a la ciudad que mires. Toca uno para dejarlo fijo en otra.',
          'They follow the city you are viewing. Tap one to keep it on another.',
        )
      : _t(
          'Siguen a la ciudad que mires. Cuando pongas uno, aquí podrás '
              'dejarlo fijo en otra.',
          'They follow the city you are viewing. Once you add one, you can '
              'keep it on another city from here.',
        );
  String get widgetFollows => _t('la de la app', 'same as the app');
  String get changeWidgetCity => _t('Cambiar la ciudad', 'Change the city');

  // Fuentes y privacidad.
  String get more => _t('Más', 'More');
  String get appTitle => _t('La aplicación', 'The app');
  String get about => _t('Fuentes y privacidad', 'Sources and privacy');
  String get back => _t('Volver', 'Back');
  String get sourcesTitle =>
      _t('De dónde salen los datos', 'Where the data comes from');
  String get sourcesText => _t(
    'La previsión y la búsqueda de ciudades son de Open-Meteo, con licencia '
        'CC BY 4.0. Cala redondea los datos y los convierte en dibujo. Los días pasados son '
        'los del propio servicio, no medidas de una estación.',
    'The forecast and the city search come from Open-Meteo, under the '
        'CC BY 4.0 licence. Cala rounds the data and turns it into a drawing. '
        'Past days come from the same service, not from weather stations.',
  );
  String get backupText => _t(
    'Si Open-Meteo no responde, la previsión es de MET Norway, también con '
        'licencia CC BY 4.0.',
    'If Open-Meteo does not respond, the forecast comes from MET Norway, also '
        'under the CC BY 4.0 licence.',
  );
  String get dataLicence => _t('Licencia CC BY 4.0', 'CC BY 4.0 licence');
  String get dataLicenceUrl =>
      'https://creativecommons.org/licenses/by/4.0/deed.$code';
  String get weatherData => _t('El tiempo', 'The weather');
  String get backupTitle => _t('De reserva', 'As a backup');
  String without(String what) => _t('Sin $what', 'No $what');
  String get accounts => _t('cuentas', 'accounts');
  String get ads => _t('anuncios', 'ads');
  String get statistics => _t('estadísticas', 'statistics');
  String get privacyTitle => _t('Privacidad', 'Privacy');
  List<String> get privacyTexts => code == 'es' ? _privacyEs : _privacyEn;

  /// Título y resumen de cada texto de [privacyTexts], desde el segundo.
  List<(String, String)> get privacyShort => code == 'es'
      ? const [
          ('Tu ubicación', 'Se guarda y se envía redondeada'),
          ('El nombre de tu ciudad', 'Lo da el servicio de mapas del móvil'),
          ('Lo que se envía', 'Coordenadas, IP y nombres de ciudad'),
          ('Lo que se guarda', 'Tus ciudades y el diario, en este móvil'),
          ('Al compartir', 'La imagen va a la app que elijas'),
        ]
      : const [
          ('Your location', 'Rounded before saving or sending'),
          ('The name of your city', 'From your phone\'s map service'),
          ('What is sent', 'Coordinates, IP and city names'),
          ('What is saved', 'Your cities and diary, on this phone'),
          ('When you share', 'The image goes to the app you choose'),
        ];
  String get updatesTitle => _t('Actualizaciones', 'Updates');
  String get updatesShort =>
      _t('GitHub recibe la IP del móvil', 'GitHub receives your phone\'s IP');
  String get codeTitle => _t('Código fuente', 'Source code');
  String get codeText => _t(
    'Se puede leer entero en GitHub. Todos los derechos reservados.',
    'You can read all of it on GitHub. All rights reserved.',
  );
  String get playLink => _t('Cala en Google Play', 'Cala on Google Play');
  String get codeLink => _t('Ver el código', 'View the code');
  String get licencesTitle => _t('Licencias', 'Licences');
  String get fontLicence => _t(
    'Letra: Pixelify Sans modificada (SIL OFL 1.1)',
    'Font: modified Pixelify Sans (SIL OFL 1.1)',
  );
  String get fontName =>
      _t('Pixelify Sans (modificada)', 'Pixelify Sans (modified)');
  String get otherSoftware =>
      _t('Programas de otros autores', 'Third-party software');

  static const _privacyEs = [
    'Cala no tiene cuentas, anuncios ni estadísticas de uso, y no guarda nada '
        'en ningún servidor propio.',
    'Si usas tu ubicación, puedes dar la precisa o solo la aproximada: con la '
        'aproximada puede salir la ciudad de al lado. Se redondea a 2 decimales '
        '(cerca de un kilómetro) antes de guardarla en el móvil o enviarla al '
        'servicio del tiempo. Mientras la tengas elegida, se vuelve a mirar al usar la '
        'app. Con la app cerrada, solo si enciendes «Seguir mi ubicación»: '
        'entonces se mira cada hora, más o menos, y al cambiar de red.',
    'Para decirte en qué ciudad estás, tu posición llega sin redondear al '
        'servicio de mapas del móvil, que suele ser el de Google. Cala no la '
        'guarda.',
    'Para darte la previsión, las coordenadas redondeadas y la dirección IP del móvil '
        'llegan al servicio del tiempo. Si buscas una ciudad, también llega el '
        'nombre que escribes. También se envía el nombre de la ciudad que '
        'miras, incluida la de tu ubicación, para saber cuánta gente vive allí '
        'y elegir el paisaje. Con un widget o el fondo que cambia puestos, o los avisos o la '
        'notificación del tiempo encendidos, también se pide con la app cerrada, cada hora, más o menos, y al cambiar de red, '
        'para la última ciudad que hayas mirado y las que hayas fijado en un '
        'widget.',
    'Tus ciudades y la última previsión de cada una se guardan solo en este '
        'móvil. Los datos de una ciudad se borran al quitarla, y todos, al '
        'desinstalar la app o borrar sus datos. El diario también se queda aquí: '
        'guarda el tiempo de cada día, sin la ciudad, y se puede borrar.',
    'Al compartir, la imagen va a la aplicación que elijas. Si es de tu '
        'ubicación, no dice el lugar, salvo que enciendas «Compartir con ubicación».',
  ];
  static const _privacyEn = [
    'Cala has no accounts, ads or usage statistics, and stores nothing on any '
        'server of its own.',
    'If you use your location, you can give the precise one or only the '
        'approximate one, which may show the city next door. It is rounded to '
        '2 decimal places (about one kilometre) before it is saved on your '
        'phone or sent to the weather service. While it is selected, it is checked again '
        'when you use the app. While the app is closed, only if you turn on '
        '“Follow my location”: then it is checked about once an hour and when the network changes.',
    'To tell you which city you are in, your position reaches your phone\'s '
        'map service, usually Google\'s, without rounding. Cala does not save '
        'it.',
    'To give you the forecast, the rounded coordinates and your phone\'s IP address '
        'reach the weather service. If you search for a city, so does the name '
        'you type. The name of the city you are viewing, including the one at '
        'your location, is also sent, to find out how many people live there '
        'and choose the scenery. With a widget or the changing wallpaper on your home screen, or alerts or '
        'the weather notification turned on, '
        'it is also requested while the app is closed, about once an hour and when the network changes, '
        'for the last city you viewed and any city you have set on a widget.',
    'Your cities and the latest forecast for each one are saved only on this '
        'phone. A city\'s data is deleted when you remove it, and everything is '
        'deleted when you uninstall the app or clear its data. The diary stays '
        'here too: it saves each day\'s weather, without the city, and you can '
        'delete it.',
    'When you share, the image goes to the app you choose. If it shows your '
        'location, it does not name the place unless you turn on “Share with '
        'location”.',
  ];
}

String _two(int n) => '$n'.padLeft(2, '0');
String _capital(String s) => s[0].toUpperCase() + s.substring(1);

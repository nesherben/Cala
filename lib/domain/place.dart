import '../core/strings.dart';

class Place {
  /// Las coordenadas se redondean aquí: nunca se guardan ni se envían exactas.
  Place({
    required this._name,
    required double lat,
    required double lon,
    required this.timezone,
    this.region,
    this.isHere = false,
  }) : lat = _round(lat),
       lon = _round(lon);

  factory Place.fromJson(Map<String, dynamic> j) => Place(
    name: j['name'] as String,
    lat: (j['lat'] as num).toDouble(),
    lon: (j['lon'] as num).toDouble(),
    timezone: j['timezone'] as String,
    region: j['region'] as String?,
    // Las versiones anteriores solo guardaban el nombre.
    isHere: j['here'] as bool? ?? j['name'] == hereName,
  );

  /// Con este nombre se guardaba antes la ubicación del móvil.
  static const hereName = 'Mi ubicación';

  final String _name;

  /// El de la ubicación del móvil cambia con el idioma.
  String get name => isHere ? tr.myLocation : _name;
  final double lat, lon;

  /// Zona IANA, por ejemplo Europe/Madrid.
  final String timezone;

  /// «Ohio, Estados Unidos», para distinguir dos ciudades que se llaman igual.
  final String? region;

  /// Es la ubicación del móvil, no una ciudad buscada.
  final bool isHere;

  static double _round(double v) => (v * 100).round() / 100;

  Place withTimezone(String timezone) => timezone == this.timezone
      ? this
      : Place(
          name: name,
          lat: lat,
          lon: lon,
          timezone: timezone,
          region: region,
          isHere: isHere,
        );

  bool isSameSpot(Place other) => other.lat == lat && other.lon == lon;

  /// La misma entrada de la lista de ciudades.
  bool isSame(Place other) => isSameSpot(other) && other.isHere == isHere;

  Map<String, dynamic> toJson() => {
    'name': name,
    'lat': lat,
    'lon': lon,
    'timezone': timezone,
    'region': ?region,
    'here': isHere,
  };
}

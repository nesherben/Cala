import 'dart:math' as math;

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
    this.spot,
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
    spot: j['spot'] as String?,
  );

  /// Con este nombre se guardaba antes la ubicación del móvil.
  static const hereName = 'Mi ubicación';

  final String _name;

  /// El de la ubicación del móvil es el pueblo o la ciudad donde está o, si no
  /// se sabe, «Mi ubicación».
  String get name => isHere ? spot ?? tr.myLocation : _name;
  final double lat, lon;

  /// Zona IANA, por ejemplo Europe/Madrid.
  final String timezone;

  /// «Ohio, Estados Unidos», para distinguir dos ciudades que se llaman igual.
  final String? region;

  /// Es la ubicación del móvil, no una ciudad buscada.
  final bool isHere;

  /// En la ubicación del móvil, el pueblo o la ciudad; `null` si no se sabe.
  final String? spot;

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
          spot: spot,
        );

  Place withSpot(String spot) => Place(
    name: _name,
    lat: lat,
    lon: lon,
    timezone: timezone,
    region: region,
    isHere: isHere,
    spot: spot,
  );

  bool isSameSpot(Place other) => other.lat == lat && other.lon == lon;

  /// Distancia aproximada: basta para saber si el móvil ha cambiado de sitio.
  double kmTo(Place other) {
    final width = math.cos((lat + other.lat) / 2 * math.pi / 180);
    final east = ((lon - other.lon + 540) % 360 - 180) * width;
    return 111.2 * math.sqrt(east * east + math.pow(lat - other.lat, 2));
  }

  /// La misma entrada de la lista de ciudades.
  bool isSame(Place other) => isSameSpot(other) && other.isHere == isHere;

  Map<String, dynamic> toJson() => {
    'name': name,
    'lat': lat,
    'lon': lon,
    'timezone': timezone,
    'region': ?region,
    'here': isHere,
    'spot': ?spot,
  };
}

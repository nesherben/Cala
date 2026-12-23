class Place {
  /// Las coordenadas se redondean aquí: nunca se guardan ni se envían exactas.
  Place({
    required this.name,
    required double lat,
    required double lon,
    required this.timezone,
  }) : lat = _round(lat),
       lon = _round(lon);

  factory Place.fromJson(Map<String, dynamic> j) => Place(
    name: j['name'] as String,
    lat: (j['lat'] as num).toDouble(),
    lon: (j['lon'] as num).toDouble(),
    timezone: j['timezone'] as String,
  );

  final String name;
  final double lat, lon;

  /// Zona IANA, por ejemplo Europe/Madrid.
  final String timezone;

  static double _round(double v) => (v * 100).round() / 100;

  Place withTimezone(String timezone) =>
      Place(name: name, lat: lat, lon: lon, timezone: timezone);

  bool isSameSpot(Place other) => other.lat == lat && other.lon == lon;

  Map<String, dynamic> toJson() => {
    'name': name,
    'lat': lat,
    'lon': lon,
    'timezone': timezone,
  };
}

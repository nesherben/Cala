import 'dart:async';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../core/strings.dart';
import '../domain/place.dart';

enum LocationFailure implements Exception {
  denied,
  deniedForever,
  turnedOff,
  notFound;

  String get message => switch (this) {
    denied || deniedForever => tr.noPermission,
    turnedOff => tr.locationOff,
    notFound => tr.locationNotFound,
  };
}

/// Dónde está el móvil, solo cuando el usuario lo pide o si ha encendido «Seguir mi ubicación». La posición exacta no
/// sale de aquí más que para preguntar el nombre de la ciudad: no se guarda, y
/// [Place] la redondea.
class LocationService {
  static const _platform = MethodChannel('cala/platform');

  /// La última posición exacta y el lugar redondeado que salió de ella.
  ({Place place, double lat, double lon})? _exact;

  /// Si la última posición era precisa. Con el permiso aproximado Android la
  /// desplaza unos 2 km, y no basta para distinguir dos ciudades vecinas.
  bool precise = false;

  /// Una vez por arranque como mucho, para no insistir.
  bool _asked = false;

  Future<Place> locate() async {
    try {
      return await _locate();
    } on LocationFailure {
      rethrow;
    } on LocationServiceDisabledException {
      throw LocationFailure.turnedOff;
    } on PermissionDeniedException {
      throw LocationFailure.denied;
    } catch (_) {
      // Permiso ya pedido, tiempo agotado o fallo del sistema.
      throw LocationFailure.notFound;
    }
  }

  Future<Place> _locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LocationFailure.turnedOff;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      // Aquí ya elige entre la precisa y la aproximada.
      _asked = true;
      permission = await Geolocator.requestPermission();
    }
    switch (permission) {
      case LocationPermission.denied || LocationPermission.unableToDetermine:
        throw LocationFailure.denied;
      case LocationPermission.deniedForever:
        throw LocationFailure.deniedForever;
      case LocationPermission.whileInUse || LocationPermission.always:
    }
    await _askPrecise();
    return _here();
  }

  /// Quien dio la aproximada con una versión anterior puede dar ahora la
  /// precisa. Si no quiere, vale la que hay.
  Future<void> _askPrecise() async {
    if (_asked) return;
    _asked = true;
    if (await Geolocator.getLocationAccuracy() ==
        LocationAccuracyStatus.reduced) {
      // Sin `Geolocator`: pediría también la de con la app cerrada, y sin explicarla.
      await _platform.invokeMethod<bool>('askPrecise');
    }
  }

  /// Si se sigue al móvil con la app cerrada. Lo guarda el lado nativo, que también lo
  /// consulta para programar las actualizaciones.
  Future<bool> follows() async {
    try {
      return await _platform.invokeMethod<bool>('followHere') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Al encenderlo, Android pregunta: antes hay que haberlo explicado. Devuelve si ha
  /// quedado encendido.
  Future<bool> setFollows(bool on) async {
    try {
      return await _platform.invokeMethod<bool>('setFollowHere', on) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Dónde está el móvil si ya hay permiso; `null` si no se puede saber. Nunca
  /// lo pide. Con la app cerrada ([closed]) Android espacia las lecturas: se espera más y
  /// vale la última que tenga el móvil, aunque sea de otra aplicación, de hasta dos horas.
  Future<Place?> current({bool closed = false}) async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return null;
      }
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      return await _here(closed: closed);
    } catch (_) {
      return null;
    }
  }

  Future<Place> _here({bool closed = false}) async {
    precise =
        await Geolocator.getLocationAccuracy() ==
        LocationAccuracyStatus.precise;
    final spot = await _position(closed: closed);
    final place = Place(
      name: Place.hereName,
      isHere: true,
      lat: spot.latitude,
      lon: spot.longitude,
      timezone: await _platform.invokeMethod<String>('timezone') ?? 'UTC',
    );
    _exact = precise
        ? (place: place, lat: spot.latitude, lon: spot.longitude)
        : null;
    return place;
  }

  /// Primero los servicios de Google y, si no contestan, el propio Android: hay
  /// móviles donde solo funciona uno de los dos.
  Future<Position> _position({bool closed = false}) async {
    final wait = Duration(seconds: closed ? 15 : 6);
    Position? recent;
    for (final system in const [false, true]) {
      final last = await Geolocator.getLastKnownPosition(
        forceAndroidLocationManager: system,
      );
      if (last == null) continue;
      final age = DateTime.now().difference(last.timestamp).inMinutes;
      // En media hora se cambia de ciudad: con la precisa, la de ahora mismo.
      if (age < (precise ? 2 : 30) && (!precise || last.accuracy <= 300)) {
        return last;
      }
      if (age < (closed ? 120 : 30)) recent ??= last;
    }
    try {
      return await _current(wait, system: false);
    } on TimeoutException {
      try {
        return await _current(wait, system: true);
      } on TimeoutException {
        if (recent == null) rethrow;
        return recent;
      }
    }
  }

  Future<Position> _current(Duration wait, {required bool system}) =>
      Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          forceLocationManager: system,
          // Con la mínima, algunos móviles no despiertan ninguna fuente; con la
          // máxima, bajo techo no llega a tiempo. Esta acierta a unos 100 m.
          accuracy: LocationAccuracy.medium,
          timeLimit: wait,
        ),
      );

  /// El pueblo o la ciudad de un lugar, según el servicio de mapas del móvil.
  /// Con la posición exacta si se acaba de saber: redondeada puede caer en la
  /// ciudad de al lado. `null` si no lo sabe.
  Future<String?> nameOf(Place place) async {
    final exact = _exact;
    final (lat, lon) = exact != null && exact.place.isSameSpot(place)
        ? (exact.lat, exact.lon)
        : (place.lat, place.lon);
    try {
      final name = await _platform
          .invokeMethod<String>('placeName', [lat, lon, tr.code])
          .timeout(const Duration(seconds: 8));
      return name == null || name.trim().isEmpty ? null : name.trim();
    } catch (_) {
      // Sin red, o un móvil sin ese servicio: se queda «Mi ubicación».
      return null;
    }
  }

  Future<void> openAppSettings() => Geolocator.openAppSettings();
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();
}

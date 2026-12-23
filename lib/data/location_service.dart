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

/// Ubicación aproximada, solo cuando el usuario la pide.
class LocationService {
  static const _platform = MethodChannel('cala/platform');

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
      permission = await Geolocator.requestPermission();
    }
    switch (permission) {
      case LocationPermission.denied || LocationPermission.unableToDetermine:
        throw LocationFailure.denied;
      case LocationPermission.deniedForever:
        throw LocationFailure.deniedForever;
      case LocationPermission.whileInUse || LocationPermission.always:
    }
    return _here();
  }

  /// Dónde está el móvil si ya hay permiso; `null` si no se puede saber. Nunca
  /// lo pide.
  Future<Place?> current() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return null;
      }
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      return await _here();
    } catch (_) {
      return null;
    }
  }

  Future<Place> _here() async {
    final spot = await _position();
    return Place(
      name: Place.hereName,
      isHere: true,
      lat: spot.latitude,
      lon: spot.longitude,
      timezone: await _platform.invokeMethod<String>('timezone') ?? 'UTC',
    );
  }

  /// Primero los servicios de Google y, si no contestan, el propio Android: hay
  /// móviles donde solo funciona uno de los dos.
  Future<Position> _position() async {
    for (final system in const [false, true]) {
      final last = await Geolocator.getLastKnownPosition(
        forceAndroidLocationManager: system,
      );
      if (last != null &&
          DateTime.now().difference(last.timestamp).inMinutes < 30) {
        return last;
      }
    }
    try {
      return await _current(system: false);
    } on TimeoutException {
      return _current(system: true);
    }
  }

  Future<Position> _current({required bool system}) =>
      Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          forceLocationManager: system,
          // Con la mínima, algunos móviles no despiertan ninguna fuente. El
          // permiso ya limita el resultado a la zona aproximada.
          accuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 6),
        ),
      );

  /// El pueblo o la ciudad de un lugar, según el servicio de mapas del móvil.
  /// Recibe las coordenadas ya redondeadas. `null` si no lo sabe.
  Future<String?> nameOf(Place place) async {
    try {
      final name = await _platform
          .invokeMethod<String>('placeName', [place.lat, place.lon, tr.code])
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

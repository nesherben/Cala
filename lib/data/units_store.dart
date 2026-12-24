import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/units.dart';

/// Las unidades elegidas a mano. Mientras no se elija, mandan las del país.
class UnitsStore {
  static const _key = 'units';

  /// `null` si no se han elegido o el guardado está dañado.
  Future<Units?> read() async {
    try {
      final j =
          jsonDecode((await SharedPreferencesAsync().getString(_key))!) as Map;
      return Units(
        temperature: TemperatureUnit.values.byName(j['temperature'] as String),
        wind: WindUnit.values.byName(j['wind'] as String),
        rain: RainUnit.values.byName(j['rain'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write(Units units) => SharedPreferencesAsync().setString(
    _key,
    jsonEncode({
      'temperature': units.temperature.name,
      'wind': units.wind.name,
      'rain': units.rain.name,
    }),
  );
}

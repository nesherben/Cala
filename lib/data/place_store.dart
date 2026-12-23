import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/place.dart';

/// La única ciudad guardada.
class PlaceStore {
  static const _key = 'place';

  Future<Place?> read() async {
    try {
      final text = await SharedPreferencesAsync().getString(_key);
      if (text == null) return null;
      return Place.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(Place place) =>
      SharedPreferencesAsync().setString(_key, jsonEncode(place.toJson()));
}

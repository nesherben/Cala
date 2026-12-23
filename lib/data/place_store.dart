import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/place.dart';

/// Las ciudades guardadas y cuál se está viendo.
typedef SavedPlaces = ({List<Place> all, int active});

class PlaceStore {
  static const _key = 'places';

  /// Donde las versiones anteriores guardaban su única ciudad.
  static const _oldKey = 'place';

  /// `null` si no hay ninguna.
  Future<SavedPlaces?> read() async {
    final store = SharedPreferencesAsync();
    try {
      final j = jsonDecode((await store.getString(_key))!) as Map;
      final list = j['all'] as List, active = j['active'] as int;
      final all = <Place>[];
      var chosen = 0;
      for (var i = 0; i < list.length; i++) {
        final place = _place(list[i]);
        if (place == null) continue;
        if (i == active) chosen = all.length;
        all.add(place);
      }
      if (all.isNotEmpty) return (all: all, active: chosen);
    } catch (_) {
      // Falta o está dañada: queda la de la versión anterior, si la hay.
    }
    try {
      final old = _place(jsonDecode((await store.getString(_oldKey))!));
      return old == null ? null : (all: [old], active: 0);
    } catch (_) {
      return null;
    }
  }

  Place? _place(Object? j) {
    try {
      return Place.fromJson(j! as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(SavedPlaces places) async {
    final store = SharedPreferencesAsync();
    await store.setString(
      _key,
      jsonEncode({
        'active': places.active,
        'all': [for (final p in places.all) p.toJson()],
      }),
    );
    // Si se quedara, una ubicación quitada seguiría en el móvil.
    await store.remove(_oldKey);
  }
}

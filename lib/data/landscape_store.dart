import 'package:shared_preferences/shared_preferences.dart';

import '../domain/landscape.dart';

/// El paisaje elegido en los ajustes. Al instalar, según el lugar.
class LandscapeStore {
  static const _key = 'landscape';

  Future<LandscapeChoice> read() async {
    try {
      final name = await SharedPreferencesAsync().getString(_key);
      return LandscapeChoice.values.asNameMap()[name] ?? LandscapeChoice.auto;
    } catch (_) {
      return LandscapeChoice.auto;
    }
  }

  Future<void> write(LandscapeChoice choice) =>
      SharedPreferencesAsync().setString(_key, choice.name);
}

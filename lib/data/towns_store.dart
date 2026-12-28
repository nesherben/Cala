import 'package:shared_preferences/shared_preferences.dart';

/// Si las ciudades con fondo propio lo enseñan. Al instalar, sí.
class TownsStore {
  static const _key = 'towns';

  Future<bool> read() async {
    try {
      return await SharedPreferencesAsync().getBool(_key) ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> write(bool on) => SharedPreferencesAsync().setBool(_key, on);
}

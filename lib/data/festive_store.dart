import 'package:shared_preferences/shared_preferences.dart';

/// Si la cala se adorna en las fiestas y con las estaciones. Al instalar, sí.
class FestiveStore {
  static const _key = 'festive';

  Future<bool> read() async {
    try {
      return await SharedPreferencesAsync().getBool(_key) ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> write(bool on) => SharedPreferencesAsync().setBool(_key, on);
}

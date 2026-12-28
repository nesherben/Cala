import 'package:shared_preferences/shared_preferences.dart';

/// Si Cala se ve en la pantalla LCD. Al instalar, no.
class LcdStore {
  static const _key = 'lcd';

  Future<bool> read() async {
    try {
      return await SharedPreferencesAsync().getBool(_key) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> write(bool on) => SharedPreferencesAsync().setBool(_key, on);
}

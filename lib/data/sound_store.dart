import 'package:shared_preferences/shared_preferences.dart';

/// Si la cala suena. Al instalar, no.
class SoundStore {
  static const _key = 'sound';

  Future<bool> read() async {
    try {
      return await SharedPreferencesAsync().getBool(_key) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> write(bool on) => SharedPreferencesAsync().setBool(_key, on);
}

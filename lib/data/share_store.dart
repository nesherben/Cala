import 'package:shared_preferences/shared_preferences.dart';

/// Si al compartir la ubicación del móvil se dice en qué ciudad está. Al instalar, no.
class ShareStore {
  static const _key = 'share_spot';

  Future<bool> read() async {
    try {
      return await SharedPreferencesAsync().getBool(_key) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> write(bool on) => SharedPreferencesAsync().setBool(_key, on);
}

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/backup.dart';

class BackupStore {
  static const _key = 'drive_backup';

  Future<BackupNote?> read() async {
    try {
      final text = await SharedPreferencesAsync().getString(_key);
      if (text == null) return null;
      final j = jsonDecode(text) as Map<String, dynamic>;
      return (
        auto: j['auto'] as bool,
        pending: j['pending'] as bool,
        id: j['id'] as String?,
        saved: switch (j['saved']) {
          final String s => DateTime.parse(s),
          _ => null,
        },
        days: j['days'] as int,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write(BackupNote? n) => n == null
      ? SharedPreferencesAsync().remove(_key)
      : SharedPreferencesAsync().setString(
          _key,
          jsonEncode({
            'auto': n.auto,
            'pending': n.pending,
            'id': n.id,
            'saved': n.saved?.toUtc().toIso8601String(),
            'days': n.days,
          }),
        );
}

import 'package:flutter/services.dart';

/// La versión instalada, como «1.7.2»; `null` si Android no la dice.
Future<String?> readAppVersion() async {
  try {
    return await const MethodChannel('cala/platform')
        .invokeMethod<String>('version');
  } catch (_) {
    return null;
  }
}

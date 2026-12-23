import 'dart:async';

import 'package:cala/core/strings.dart';

/// Las pruebas miran los textos en español, salvo que digan otra cosa.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  tr = const Strings('es');
  await testMain();
}

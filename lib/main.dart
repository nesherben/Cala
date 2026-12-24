import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'background.dart';
import 'core/strings.dart';
import 'ui/launch_curtain.dart';

/// Con la app cerrada. Android la busca aquí por su nombre.
@pragma('vm:entry-point')
Future<void> refreshInBackground() => runInBackground();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      tr.fontName,
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ProviderScope(child: LaunchCurtain(child: CalaApp())));
}

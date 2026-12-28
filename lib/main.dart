import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'background.dart';
import 'core/strings.dart';
import 'data/lcd_store.dart';
import 'data/towns_store.dart';
import 'domain/landscape.dart';
import 'scene/lcd.dart';
import 'ui/launch_curtain.dart';
import 'wallpaper.dart';

/// Con la app cerrada. Android la busca aquí por su nombre.
@pragma('vm:entry-point')
Future<void> refreshInBackground() => runInBackground();

/// El fondo de pantalla animado, también con la app cerrada.
@pragma('vm:entry-point')
void animateWallpaper() => runWallpaper();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      tr.fontName,
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  lcd = await LcdStore().read();
  townsOn = await TownsStore().read();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ProviderScope(child: LaunchCurtain(child: CalaApp())));
}

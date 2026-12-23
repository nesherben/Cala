import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/strings.dart';
import 'ui/home/home_screen.dart';

class CalaApp extends StatefulWidget {
  const CalaApp({super.key});

  @override
  State<CalaApp> createState() => _CalaAppState();
}

class _CalaAppState extends State<CalaApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _useSystemLanguage();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _useSystemLanguage() => tr = Strings(
    pickLanguage(
      WidgetsBinding.instance.platformDispatcher.locales.map(
        (l) => l.languageCode,
      ),
    ),
  );

  /// Han cambiado el idioma del móvil con la aplicación abierta.
  @override
  void didChangeLocales(List<Locale>? locales) => setState(_useSystemLanguage);

  @override
  Widget build(BuildContext context) => MaterialApp(
    // Con otro idioma se monta todo de nuevo: no queda ningún texto del
    // anterior. Las ciudades y la previsión están fuera y no se pierden.
    key: ValueKey(tr.code),
    title: 'Cala',
    debugShowCheckedModeBanner: false,
    locale: Locale(tr.code),
    supportedLocales: [for (final c in Strings.codes) Locale(c)],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      fontFamily: 'CalaPixel',
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff1f6f9c),
        brightness: Brightness.dark,
      ),
    ),
    home: const HomeScreen(),
  );
}

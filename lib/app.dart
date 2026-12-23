import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'ui/home/home_screen.dart';

class CalaApp extends StatelessWidget {
  const CalaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Cala',
    debugShowCheckedModeBanner: false,
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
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

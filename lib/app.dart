import 'package:flutter/material.dart';

import 'ui/home/engine_trial_screen.dart';

class CalaApp extends StatelessWidget {
  const CalaApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
    title: 'Cala',
    debugShowCheckedModeBanner: false,
    home: EngineTrialScreen(),
  );
}

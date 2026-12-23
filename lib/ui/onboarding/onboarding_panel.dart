import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../about/about_button.dart';
import '../search/locate_button.dart';
import '../search/search_sheet.dart';
import '../widgets/scene_theme.dart';

/// Primer arranque. El permiso solo se pide al tocar «Usar mi ubicación».
class OnboardingPanel extends StatelessWidget {
  const OnboardingPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(tr.welcomeTitle, style: pixelText(22, t.text, bold: true)),
        const SizedBox(height: 8),
        Text(tr.welcomeText, style: pixelText(16, t.soft)),
        const SizedBox(height: 20),
        const LocateButton(filled: true),
        const SizedBox(height: 10),
        PixelButton(
          tr.searchCity,
          framed: true,
          onPressed: () => showSearchSheet(context),
        ),
        const SizedBox(height: 10),
        const AboutButton(),
        const MadeBy(),
      ],
    );
  }
}

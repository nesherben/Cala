import 'package:flutter/material.dart';

import '../../core/strings.dart';
import 'scene_theme.dart';

/// Abre una pantalla con los colores vivos de la escena.
void openScenePage(BuildContext context, Widget page) {
  final colors = SceneTheme.notifierOf(context);
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SceneTheme(notifier: colors, child: page),
    ),
  );
}

/// Pantalla de texto con «Volver» arriba.
class ScenePage extends StatelessWidget {
  const ScenePage({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: SceneTheme.of(context).back,
    body: ListView(
      padding: EdgeInsets.fromLTRB(
        18,
        MediaQuery.paddingOf(context).top + 8,
        18,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: PixelButton(
            tr.back,
            framed: true,
            onPressed: () => Navigator.pop(context),
          ),
        ),
        ...children,
      ],
    ),
  );
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 6),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: pixelText(21, SceneTheme.of(context).text, bold: true),
      ),
    ),
  );
}

class PageText extends StatelessWidget {
  const PageText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: pixelText(16, SceneTheme.of(context).text)),
  );
}

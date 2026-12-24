import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../scene/pixel_scene.dart';
import '../../scene/scene_params.dart';
import 'motion.dart';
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

/// Pantalla con «Volver» arriba y, si se quiere, la cala detrás.
class ScenePage extends StatefulWidget {
  const ScenePage({super.key, required this.children, this.title, this.scene});

  final List<Widget> children;

  /// Sobre la cala, que ocupa lo alto de la pantalla si se da [scene].
  final String? title;
  final SceneParams? scene;

  @override
  State<ScenePage> createState() => _ScenePageState();
}

class _ScenePageState extends State<ScenePage> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context), padding = MediaQuery.paddingOf(context);
    final ScenePage(:title, :scene, :children) = widget;
    final outline = pixelOutline(t.back);
    final head = Padding(
      padding: EdgeInsets.fromLTRB(18, padding.top + 8, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PixelButton(
            tr.back,
            framed: scene == null,
            filled: scene != null,
            onPressed: () => Navigator.pop(context),
          ),
          if (title case final s?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                header: true,
                child: Text(
                  s,
                  style: pixelText(
                    26,
                    t.text,
                  ).copyWith(height: 1.1, shadows: outline),
                ),
              ),
            ),
        ],
      ),
    );
    return Scaffold(
      backgroundColor: t.back,
      body: Stack(
        children: [
          ListView(
            controller: _scroll,
            padding: EdgeInsets.only(bottom: 24 + padding.bottom),
            children: [
              if (scene case final s?)
                Stack(
                  children: [
                    Positioned.fill(
                      child: ExcludeSemantics(
                        child: PixelScene(params: s.bare),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: padding.top + 210,
                        minWidth: double.infinity,
                      ),
                      child: head,
                    ),
                  ],
                )
              else
                head,
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, child) in children.indexed)
                      Appear(order: i, child: child),
                  ],
                ),
              ),
            ],
          ),
          // Al desplazar, el texto no se mezcla con la barra de estado.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: padding.top,
            child: ListenableBuilder(
              listenable: _scroll,
              builder: (_, _) => ColoredBox(
                color: _scroll.hasClients && _scroll.offset > 8
                    ? t.back
                    : Colors.transparent,
              ),
            ),
          ),
        ],
      ),
    );
  }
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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../home/home_controller.dart';
import '../widgets/scene_theme.dart';
import 'about_screen.dart';

class AboutButton extends ConsumerWidget {
  const AboutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelButton(
    tr.about,
    onPressed: () {
      ref.read(homeProvider.notifier).pause();
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SceneTheme(
            notifier: SceneTheme.notifierOf(context),
            child: const AboutScreen(),
          ),
        ),
      );
    },
  );
}

/// La firma, al final de la pantalla.
class MadeBy extends StatelessWidget {
  const MadeBy({super.key});

  @override
  Widget build(BuildContext context) =>
      Text(tr.madeBy, style: pixelText(14, SceneTheme.of(context).soft));
}

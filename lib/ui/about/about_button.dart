import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../home/home_controller.dart';
import '../widgets/scene_theme.dart';
import 'about_screen.dart';

class AboutButton extends ConsumerWidget {
  const AboutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelButton(
    'Fuentes y privacidad',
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

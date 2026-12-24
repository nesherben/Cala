import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../scene/bitmaps.dart';
import '../widgets/scene_theme.dart';
import '../widgets/sky_icon.dart';
import 'sound_controller.dart';

/// Altavoz que enciende y apaga los sonidos de la cala.
class SoundButton extends ConsumerWidget {
  const SoundButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = SceneTheme.of(context), on = ref.watch(soundProvider);
    return Semantics(
      container: true,
      button: true,
      toggled: on,
      label: tr.sound,
      excludeSemantics: true,
      onTap: ref.read(soundProvider.notifier).toggle,
      child: InkWell(
        onTap: ref.read(soundProvider.notifier).toggle,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: PixelIcon(
              on ? soundOnBitmap : soundOffBitmap,
              color: t.text,
              outline: t.back,
              size: 18,
            ),
          ),
        ),
      ),
    );
  }
}

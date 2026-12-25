import 'package:flutter/material.dart';

import '../../scene/bitmaps.dart';
import 'scene_theme.dart';
import 'sky_icon.dart';

/// Flecha de anterior o siguiente.
class PixelTurn extends StatelessWidget {
  const PixelTurn(
    this.label, {
    super.key,
    required this.quarters,
    required this.onPressed,
  });

  final String label;
  final int quarters;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        child: RotatedBox(
          quarterTurns: quarters,
          child: PixelIcon(
            downBitmap,
            color: onPressed == null ? t.dim : t.text,
            size: 18,
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import 'motion.dart';
import 'scene_theme.dart';

/// Interruptor cuadrado con su texto. Se toca en cualquier parte.
class PixelToggle extends StatelessWidget {
  const PixelToggle(
    this.label, {
    super.key,
    required this.on,
    required this.onChanged,
  });

  final String label;
  final bool on;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return Semantics(
      toggled: on,
      label: label,
      onTap: onChanged,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              Container(
                width: 44,
                height: 24,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: on ? t.soft : null,
                  border: Border.all(color: t.soft, width: 2),
                ),
                child: AnimatedAlign(
                  duration: motion(context, 120),
                  alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(width: 16, color: on ? t.back : t.soft),
                ),
              ),
              Flexible(child: Text(label, style: pixelText(16, t.text))),
            ],
          ),
        ),
      ),
    );
  }
}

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
    this.atEnd = false,
  });

  final String label;
  final bool on;
  final VoidCallback onChanged;

  /// Con el interruptor en el margen derecho, como en las tarjetas de los ajustes.
  final bool atEnd;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    final text = Text(label, style: pixelText(16, t.text));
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
            mainAxisSize: atEnd ? MainAxisSize.max : MainAxisSize.min,
            spacing: 10,
            children: [
              if (atEnd) Expanded(child: text),
              PixelSwitch(on: on),
              if (!atEnd) Flexible(child: text),
            ],
          ),
        ),
      ),
    );
  }
}

/// Solo el dibujo: lo toca y lo cuenta quien lo lleva.
class PixelSwitch extends StatelessWidget {
  const PixelSwitch({super.key, required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return Container(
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
    );
  }
}

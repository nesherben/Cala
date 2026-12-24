import 'package:flutter/material.dart';

import '../../core/units.dart';
import 'scene_theme.dart';

/// Un valor con su unidad al lado, en pequeño.
class MeasureText extends StatelessWidget {
  const MeasureText(this.measure, {super.key, required this.size, this.color});

  final Measure measure;
  final double size;

  /// Con un color dado, la unidad lleva el mismo; si no, uno más suave.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return Text.rich(
      TextSpan(
        text: measure.value,
        children: [
          TextSpan(
            text: measure.unit,
            style: TextStyle(fontSize: size * .76, color: color ?? t.soft),
          ),
        ],
      ),
      style: pixelText(size, color ?? t.text),
    );
  }
}

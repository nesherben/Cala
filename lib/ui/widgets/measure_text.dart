import 'package:flutter/material.dart';

import '../../core/units.dart';
import 'scene_theme.dart';

/// Un valor con su unidad en pequeño: al lado o, en los grados, debajo del «°».
class MeasureText extends StatelessWidget {
  const MeasureText(this.measure, {super.key, required this.size, this.color});

  final Measure measure;
  final double size;

  /// Con un color dado, la unidad lleva el mismo; si no, uno más suave.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    if (measure.value.endsWith('°')) {
      final big = MediaQuery.textScalerOf(context).scale(size);
      return Semantics(
        label: '$measure',
        excludeSemantics: true,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Text(measure.value, style: pixelText(size, color ?? t.text)),
            // La letra mide de ancho lo que el grado y baja un punto de la línea.
            Positioned(
              right: 0,
              bottom: big * .08,
              child: Text(
                measure.unit,
                // Ya va a la medida del número.
                textScaler: TextScaler.noScaling,
                style: pixelText(big * .55, color ?? t.soft),
              ),
            ),
          ],
        ),
      );
    }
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

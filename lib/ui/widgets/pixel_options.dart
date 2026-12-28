import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'scene_theme.dart';

/// Botones de los que solo hay uno elegido.
class PixelOptions<T> extends StatelessWidget {
  const PixelOptions(
    this.values, {
    super.key,
    required this.chosen,
    required this.label,
    required this.onChoose,
    this.stretch = false,
    this.even = false,
  });

  final List<T> values;
  final T chosen;
  final String Function(T) label;
  final ValueChanged<T> onChoose;

  /// De margen a margen.
  final bool stretch;

  /// En columnas iguales, tantas como quepan.
  final bool even;

  @override
  Widget build(BuildContext context) {
    final buttons = [
      for (final v in values)
        PixelButton(
          label(v),
          framed: true,
          tight: even,
          filled: v == chosen,
          onPressed: () => onChoose(v),
        ),
    ];
    Widget option(int i, Widget button) => MergeSemantics(
      child: Semantics(
        selected: values[i] == chosen,
        inMutuallyExclusiveGroup: true,
        child: button,
      ),
    );
    if (even) return _columns(context, buttons, option);
    if (stretch) return PixelRow(buttons, wrap: option);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [for (final (i, b) in buttons.indexed) option(i, b)],
    );
  }

  static Widget _columns(
    BuildContext context,
    List<PixelButton> buttons,
    Widget Function(int, Widget) option,
  ) => LayoutBuilder(
    builder: (context, box) {
      final n = buttons.length;
      final widest = [for (final b in buttons) b.widthIn(context)]
          .reduce(math.max);
      var columns = ((box.maxWidth + 8) ~/ (widest + 8)).clamp(1, n);
      // Ninguno solo en la última fila, si se puede evitar.
      if (columns > 2 && n % columns == 1) columns--;
      final width = (box.maxWidth - 8 * (columns - 1)) / columns;
      return Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final (i, b) in buttons.indexed)
            // Un pelo menos, por el redondeo.
            SizedBox(width: width - .01, child: option(i, b)),
        ],
      );
    },
  );
}

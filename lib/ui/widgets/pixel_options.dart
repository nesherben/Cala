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
  });

  final List<T> values;
  final T chosen;
  final String Function(T) label;
  final ValueChanged<T> onChoose;

  /// De margen a margen.
  final bool stretch;

  @override
  Widget build(BuildContext context) {
    final buttons = [
      for (final v in values)
        PixelButton(
          label(v),
          framed: true,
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
    if (stretch) return PixelRow(buttons, wrap: option);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [for (final (i, b) in buttons.indexed) option(i, b)],
    );
  }
}

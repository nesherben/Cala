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
  });

  final List<T> values;
  final T chosen;
  final String Function(T) label;
  final ValueChanged<T> onChoose;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final v in values)
        MergeSemantics(
          child: Semantics(
            selected: v == chosen,
            inMutuallyExclusiveGroup: true,
            child: PixelButton(
              label(v),
              framed: true,
              filled: v == chosen,
              onPressed: () => onChoose(v),
            ),
          ),
        ),
    ],
  );
}

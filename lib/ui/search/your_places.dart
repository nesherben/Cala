import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../domain/place.dart';
import '../widgets/scene_theme.dart';

/// Las ciudades guardadas. La que se está viendo no se puede quitar.
class YourPlaces extends StatelessWidget {
  const YourPlaces({
    super.key,
    required this.places,
    required this.active,
    required this.onChoose,
    required this.onRemove,
  });

  final List<Place> places;
  final Place? active;

  /// `null` mientras se carga otra.
  final ValueChanged<Place>? onChoose, onRemove;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Semantics(
            header: true,
            child: Text(tr.yourCities, style: pixelText(14, t.soft)),
          ),
        ),
        for (final p in places)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: _row(context, p),
          ),
      ],
    );
  }

  Widget _row(BuildContext context, Place p) {
    final t = SceneTheme.of(context);
    final chosen = identical(p, active);
    final ink = chosen ? t.back : t.text;
    final repeated = places.where((o) => o.name == p.name).length > 1;
    final name = Semantics(
      button: true,
      selected: chosen,
      child: InkWell(
        onTap: onChoose == null ? null : () => onChoose!(p),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: chosen ? t.text : null,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.name, style: pixelText(17, ink)),
              if (p.spot != null
                      ? tr.myLocation
                      : repeated
                      ? p.region
                      : null
                  case final detail?)
                Text(detail, style: pixelText(14, chosen ? t.back : t.soft)),
            ],
          ),
        ),
      ),
    );
    if (chosen) return name;
    final remove = PixelButton(
      tr.remove,
      semanticsLabel: '${tr.remove} ${p.name}',
      onPressed: onRemove == null ? null : () => onRemove!(p),
    );
    // Con letra grande no caben los dos en una línea.
    return MediaQuery.textScalerOf(context).scale(10) > 13
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              name,
              Align(alignment: Alignment.centerLeft, child: remove),
            ],
          )
        : Row(
            children: [
              Expanded(child: name),
              remove,
            ],
          );
  }
}

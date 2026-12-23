import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/sky_kind.dart';
import '../../scene/palettes.dart';
import '../../scene/pixel_scene.dart';
import '../../scene/scene_params.dart';

/// Pantalla provisional de la prueba corta del motor. Se borra en la fase 3.
class EngineTrialScreen extends StatefulWidget {
  const EngineTrialScreen({super.key});

  @override
  State<EngineTrialScreen> createState() => _EngineTrialScreenState();
}

class _EngineTrialScreenState extends State<EngineTrialScreen> {
  static const _names = {
    SkyKind.clear: 'Despejado',
    SkyKind.partly: 'Nubes y claros',
    SkyKind.cloudy: 'Cubierto',
    SkyKind.fog: 'Niebla',
    SkyKind.rain: 'Lluvia',
    SkyKind.snow: 'Nieve',
    SkyKind.storm: 'Tormenta',
  };
  static const _clouds = {
    SkyKind.clear: 5.0,
    SkyKind.partly: 45.0,
    SkyKind.fog: 60.0,
  };

  double _hour = 16;
  SkyKind _sky = SkyKind.clear;
  ScenePalette _palette = ScenePalette.day;
  final _costs = <int>[];
  String _stats = 'Midiendo…';

  void _onCost(Duration cost) {
    _costs.add(cost.inMicroseconds);
    if (_costs.length < 80) return;
    _costs.sort();
    String ms(int us) => (us / 1000).toStringAsFixed(1).replaceAll('.', ',');
    _stats =
        'Cálculo: ${ms(_costs[40])} ms normal, ${ms(_costs.last)} ms máximo';
    if (!kReleaseMode) debugPrint('[motor] ${_sky.name} $_hour h: $_stats');
    _costs.clear();
  }

  @override
  Widget build(BuildContext context) {
    Color c(int i) => Color(_palette.argb(i));
    final text = TextStyle(color: c(4), fontSize: 16);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Iconos claros: el cielo y el fondo son siempre de tono medio u oscuro.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: c(0),
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            SizedBox(
              height: (MediaQuery.sizeOf(context).height * .58).clamp(360, 620),
              child: PixelScene(
                params: SceneParams(
                  hour: _hour,
                  sky: _sky,
                  cloud: _clouds[_sky] ?? 95,
                  windKmh: _sky == SkyKind.storm ? 38 : 12,
                  sunrise: 7.6,
                  sunset: 18.4,
                ),
                onFrameCost: _onCost,
                onPalette: (p) => setState(() => _palette = p),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_hour.toInt()}:00',
                    style: text.copyWith(fontSize: 22),
                  ),
                  Slider(
                    value: _hour,
                    max: 23,
                    divisions: 23,
                    label: '${_hour.toInt()} h',
                    activeColor: c(4),
                    inactiveColor: c(1),
                    onChanged: (v) => setState(() => _hour = v),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final sky in SkyKind.values)
                        TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: sky == _sky ? c(4) : c(1),
                            foregroundColor: sky == _sky ? c(0) : c(4),
                            shape: const RoundedRectangleBorder(),
                          ),
                          onPressed: () => setState(() => _sky = sky),
                          child: Text(_names[sky]!),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(_stats, style: text.copyWith(color: c(3))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

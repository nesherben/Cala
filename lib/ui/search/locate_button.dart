import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/weather_failure.dart';
import '../../data/location_service.dart';
import '../home/home_controller.dart';
import '../providers.dart';
import '../widgets/scene_theme.dart';

/// «Usar mi ubicación», con sus avisos y el botón a los ajustes que toque.
class LocateButton extends ConsumerStatefulWidget {
  const LocateButton({super.key, this.filled = false, this.onDone});

  final bool filled;
  final VoidCallback? onDone;

  @override
  ConsumerState<LocateButton> createState() => _LocateButtonState();
}

class _LocateButtonState extends ConsumerState<LocateButton> {
  bool _busy = false;
  String? _message;
  LocationFailure? _failure;

  Future<void> _locate() async {
    setState(() {
      _busy = true;
      _message = 'Buscando tu ubicación';
      _failure = null;
    });
    try {
      final place = await ref.read(locationProvider).locate();
      if (!mounted) return;
      await ref.read(homeProvider.notifier).choose(place);
      if (!mounted) return;
      _message = null;
      widget.onDone?.call();
    } on LocationFailure catch (e) {
      _failure = e;
      _message = e.message;
    } on WeatherFailure catch (e) {
      _message = '${e.message}. No he podido cargar el tiempo.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    final service = ref.read(locationProvider);
    final (label, open) = switch (_failure) {
      LocationFailure.deniedForever => (
        'Abrir ajustes de la app',
        service.openAppSettings,
      ),
      LocationFailure.turnedOff => (
        'Abrir ajustes de ubicación',
        service.openLocationSettings,
      ),
      _ => (null, null),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelButton(
          'Usar mi ubicación',
          filled: widget.filled,
          framed: !widget.filled,
          onPressed: _busy ? null : _locate,
        ),
        if (_message case final message?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(message, style: pixelText(16, t.text)),
            ),
          ),
        if (label != null) PixelButton(label, onPressed: open),
      ],
    );
  }
}

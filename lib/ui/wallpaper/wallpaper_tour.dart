import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/wallpaper.dart';
import '../../domain/scene_mapping.dart';
import '../../domain/sky_kind.dart';
import '../../scene/cat_play.dart';
import '../../scene/detail.dart';
import '../../scene/detail_canvas.dart';
import '../../scene/scene_colors.dart';
import '../../scene/scene_engine.dart';
import '../../scene/scene_params.dart';
import '../../scene/snapshot.dart';
import '../share/share_card.dart';

/// Lo que se ve en un momento del recorrido.
typedef TourStop = ({int hour, SkyKind sky, bool night});

/// El fondo que cambia solo, a cámara rápida: un día de muestra que empieza en la escena de
/// ahora y pasa por varios tiempos. El de verdad solo cambia una vez por hora.
class WallpaperTour extends StatefulWidget {
  const WallpaperTour(
    this.scene,
    this.info, {
    super.key,
    required this.stop,
    this.paused = false,
  });

  final SceneParams scene;
  final WallpaperInfo info;

  /// Donde se avisa de la hora y el tiempo que se ven.
  final ValueNotifier<TourStop?> stop;
  final bool paused;

  /// Horas que pasan en cada segundo, y los segundos que se ve al empezar el tiempo de ahora.
  static const hoursPerSecond = 1.0, now = 2.0;

  /// El tiempo de cada tres horas, desde medianoche. La lluvia y la tormenta, de día, que es
  /// cuando lucen; la noche y el ocaso, casi sin nubes.
  static SkyKind _skyAt(double hour, {required bool cold}) =>
      switch (hour ~/ 3) {
        // Nieve, solo donde hace frío.
        1 => cold ? SkyKind.snow : SkyKind.fog,
        2 || 7 => SkyKind.partly,
        3 => SkyKind.cloudy,
        4 => SkyKind.rain,
        5 => SkyKind.storm,
        _ => SkyKind.clear,
      };

  /// La escena a los [seconds] de empezar, a la hora [start].
  static SceneParams at(SceneParams scene, double start, double seconds) {
    final hour = (start + seconds * hoursPerSecond) % 24;
    return dreamScene(
      scene,
      hour: hour,
      sky: seconds < now
          ? scene.sky
          : _skyAt(hour, cold: (scene.celsius ?? 20) < 10),
    );
  }

  @override
  State<WallpaperTour> createState() => _WallpaperTourState();
}

typedef _Frame = ({ui.Image image, List<Detail> details, List<int> argb});

class _WallpaperTourState extends State<WallpaperTour> {
  static const _dt = .062;

  late final AppLifecycleListener _lifecycle;
  late final double _start = widget.scene.hour;
  final _state = SceneState();
  final _play = CatPlay();
  final _frame = ValueNotifier<_Frame?>(null);
  late SceneEngine _engine;
  late int _height;
  Timer? _timer;
  double _seconds = 0;
  bool _hidden = false, _visible = true, _busy = false;

  @override
  void initState() {
    super.initState();
    _measure();
    _state.advance(widget.scene, snap: true);
    _lifecycle = AppLifecycleListener(
      onHide: () => _setHidden(true),
      onShow: () => _setHidden(false),
    );
    _render();
  }

  void _measure() {
    int cells(int pixels) =>
        (pixels + widget.info.cell - 1) ~/ widget.info.cell;
    _height = cells(widget.info.height);
    _engine = SceneEngine(cells(widget.info.width), wallpaperRows(_height));
  }

  void _setHidden(bool hidden) {
    _hidden = hidden;
    _updateTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    _updateTimer();
  }

  @override
  void didUpdateWidget(WallpaperTour old) {
    super.didUpdateWidget(old);
    if (old.info != widget.info) _measure();
    _updateTimer();
  }

  void _updateTimer() {
    if (_visible && !_hidden && !widget.paused) {
      _timer ??= Timer.periodic(
        const Duration(milliseconds: 62),
        (_) => _step(),
      );
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _step() {
    _seconds += _dt;
    final now = WallpaperTour.at(widget.scene, _start, _seconds);
    final blown = _dt * _state.wind;
    _state
      ..windRun = (_state.windRun ?? 0) + blown
      ..windDrift = (_state.windDrift ?? 0) + blown * _state.blow
      ..advance(now);
    _play.tick(_dt);
    widget.stop.value = (
      hour: now.hour.floor(),
      sky: now.sky,
      night: now.hour < now.sunrise || now.hour >= now.sunset,
    );
    _render();
  }

  void _render() {
    // Nunca dos conversiones a la vez.
    if (_busy) return;
    _busy = true;
    final colors = SceneColors(
      _engine.render(_state, _seconds, play: _play, motes: true),
    );
    final details = [..._engine.details];
    pixelImage(
      wallpaperPixels(_engine, _height, colors),
      _engine.width,
      _height,
    ).then((image) {
      _busy = false;
      if (!mounted) return image.dispose();
      final old = _frame.value;
      _frame.value = (image: image, details: details, argb: colors.argb);
      old?.image.dispose();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _frame.value?.image.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _TourPainter(_frame, widget.info.cell),
    ),
  );
}

/// Cubre todo el hueco, centrado, como la vista previa del fijo.
class _TourPainter extends CustomPainter {
  _TourPainter(this.frame, this.dots) : super(repaint: frame);

  final ValueNotifier<_Frame?> frame;

  /// Píxeles del móvil por punto de la escena.
  final int dots;

  @override
  void paint(Canvas canvas, Size size) {
    final now = frame.value;
    if (now == null) return;
    final w = now.image.width.toDouble(), h = now.image.height.toDouble();
    final cell = math.max(size.width / w, size.height / h);
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate((size.width - w * cell) / 2, (size.height - h * cell) / 2);
    canvas.drawImageRect(
      now.image,
      Rect.fromLTWH(0, 0, w, h),
      Rect.fromLTWH(0, 0, w * cell, h * cell),
      Paint()..filterQuality = FilterQuality.none,
    );
    drawDetails(canvas, now.details, now.argb, dots, unit: cell / dots);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TourPainter old) => old.frame != frame;
}

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'cat_play.dart';
import 'detail.dart';
import 'detail_canvas.dart';
import 'painters/digit_painter.dart';
import 'lcd.dart';
import 'palettes.dart';
import 'pixel_sweep.dart';
import 'scene_colors.dart';
import 'scene_engine.dart';
import 'scene_params.dart';

/// Una imagen y lo que lleva encima, más fino.
typedef _Frame = ({ui.Image image, List<Detail> details, List<int> argb});

/// Escena animada a 16 imágenes por segundo.
class PixelScene extends StatefulWidget {
  const PixelScene({
    super.key,
    required this.params,
    this.place,
    this.temperatureTop,
    this.temperatureLeft = 0,
    this.playful = false,
    this.onPalette,
    this.onFrameCost,
    this.onReady,
  });

  final SceneParams params;

  /// De dónde es la escena. Al cambiar, no se pasa poco a poco del cielo y la hora de un
  /// sitio a los de otro: se vacía y se construye la nueva.
  final Object? place;

  /// La primera imagen ya se puede ver.
  final VoidCallback? onReady;

  /// Si se puede jugar con el gato.
  final bool playful;

  /// Altura mínima, en dp, a la que empiezan los dígitos de la temperatura, para
  /// no tapar los textos de encima.
  final double? temperatureTop;

  /// Margen izquierdo de la temperatura, en dp.
  final double temperatureLeft;
  final ValueChanged<ScenePalette>? onPalette;

  /// Tiempo de cálculo de cada imagen, para vigilar el rendimiento.
  final ValueChanged<Duration>? onFrameCost;

  @override
  State<PixelScene> createState() => _PixelSceneState();
}

class _PixelSceneState extends State<PixelScene> {
  static const _interval = Duration(milliseconds: 62);
  static const _stillSeconds = 4.0;

  /// Un temporizador y no un `Ticker`: este pediría un fotograma en cada
  /// refresco de la pantalla, 60 o 120 por segundo, para usar solo 16.
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;
  double _seconds = 0;
  bool _hidden = false;
  final _state = SceneState();
  late final _play = widget.playful ? CatPlay() : null;
  final _image = ValueNotifier<_Frame?>(null);
  SceneEngine? _engine;
  late Object? _place = widget.place;

  /// La escena que se está construyendo, y si toca empezar otra.
  PixelSweep? _sweep;
  bool _emptied = false;
  double _pixel = 2;
  bool _lcd = lcd;
  bool _busy = false, _first = true, _still = false, _pending = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _setHidden(true),
      onShow: () => _setHidden(false),
    );
  }

  void _setHidden(bool hidden) {
    _hidden = hidden;
    _updateTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) _renderStill();
    _still = still;
    _moving = TickerMode.valuesOf(context).enabled && !still;
    _updateTimer();
  }

  bool _moving = false;

  void _updateTimer() {
    if (_moving && !_hidden) {
      _timer ??= Timer.periodic(_interval, (_) => _step());
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _step() {
    const dt = .062;
    _seconds += dt;
    final blown = dt * _state.wind;
    _state.windRun = (_state.windRun ?? 0) + blown;
    _state.windDrift = (_state.windDrift ?? 0) + blown * _state.blow;
    _play?.tick(dt);
    _render(_seconds);
  }

  @override
  void didUpdateWidget(PixelScene old) {
    super.didUpdateWidget(old);
    // Parada, por ejemplo fuera de la vista, también cambia los colores.
    if (!_moving &&
        (old.params != widget.params ||
            _lcd != lcd ||
            old.temperatureTop != widget.temperatureTop)) {
      _renderStill();
    }
  }

  /// Dibuja al acabar el fotograma: avisar de la paleta puede reconstruir al
  /// padre, y eso no se permite a mitad de una construcción.
  void _renderStill() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _render(_still ? _stillSeconds : _seconds);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _image.value?.image.dispose();
    _image.dispose();
    super.dispose();
  }

  void _render(double seconds) {
    final engine = _engine;
    if (engine == null) return;
    // Nunca dos conversiones a la vez: comparten el mismo búfer.
    if (_busy) {
      _pending = !_moving;
      return;
    }
    _busy = true;
    _lcd = lcd;
    if (_still) _state.windRun = _state.windDrift = null;
    final watch = Stopwatch()..start();
    final still = _first || !_moving;
    final elsewhere =
        !still && (widget.place != _place || widget.params.land != _state.land);
    _place = widget.place;
    if (still) {
      _sweep = null;
    } else if (elsewhere) {
      _sweep = null;
      _emptied = true;
    }
    _state.advance(widget.params, snap: still || elsewhere);
    _play?.still = _still;
    final palette = engine.render(
      motes: true,
      _state,
      seconds,
      temperature: _temperature(engine, snap: still || elsewhere),
      play: _play,
    );
    widget.onFrameCost?.call(watch.elapsed);
    widget.onPalette?.call(palette);
    var pixels = engine.pixels;
    if (_emptied) {
      _emptied = false;
      // El color más oscuro de la escena que llega.
      final empty =
          0xFF000000 |
          palette.blue(0) << 16 |
          palette.green(0) << 8 |
          palette.red(0);
      _sweep = PixelSweep(empty, engine.width, pixels.length);
    }
    if (_sweep case final sweep?) {
      sweep.advance(pixels);
      if (sweep.isOver) {
        _sweep = null;
      } else {
        pixels = sweep.pixels;
      }
    }
    // Mientras se construye la escena, aún no han llegado.
    final details = _sweep == null ? [...engine.details] : const <Detail>[];
    final argb = details.isEmpty ? const <int>[] : SceneColors(palette).argb;
    final first = _first;
    _first = false;
    ui.decodeImageFromPixels(
      Uint8List.sublistView(pixels),
      engine.width,
      engine.height,
      ui.PixelFormat.rgba8888,
      (image) {
        _busy = false;
        if (!mounted) return image.dispose();
        final old = _image.value;
        _image.value = (image: image, details: details, argb: argb);
        old?.image.dispose();
        if (first) widget.onReady?.call();
        if (_pending) {
          _pending = false;
          _render(_still ? _stillSeconds : _seconds);
        }
      },
    );
  }

  /// Los grados que se ven, los anteriores y cuánto llevan rodando.
  int? _shown, _from;
  double _roll = 1;

  TemperatureLabel? _temperature(SceneEngine engine, {required bool snap}) {
    final now = widget.params.temperature;
    if (now != _shown) {
      _from = _shown;
      _shown = now;
      _roll = snap || _from == null ? 1 : 0;
    }
    if (now == null) return null;
    _roll = math.min(1, _roll + .16);
    final top = math.max(
      (engine.height * .17).round(),
      ((widget.temperatureTop ?? 0) / _pixel).ceil(),
    );
    final left = (widget.temperatureLeft / _pixel).round();
    return (
      value: now,
      top: top,
      left: left,
      size: temperatureSize(
        now,
        rows: math.min(engine.height - top - 34, (engine.width * .193).round()),
        columns: engine.width - left * 2,
      ),
      from: _from,
      // Arranca y frena con suavidad.
      progress: smoothstep(0, 1, _roll),
      unit: widget.params.temperatureUnit,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        // Cada píxel de la escena ocupa un número entero de píxeles físicos.
        final pixel = math.max(1.0, (box.maxWidth / 225 * dpr).round() / dpr);
        _pixel = pixel;
        final w = math.max(60, (box.maxWidth / pixel).ceil());
        final h = math.max(60, (box.maxHeight / pixel).ceil());
        if (_engine?.width != w || _engine?.height != h) {
          _engine = SceneEngine(w, h);
          if (_still) _renderStill();
        }
        final scene = RepaintBoundary(
          child: ClipRect(
            child: CustomPaint(
              size: Size.infinite,
              painter: _ScenePainter(_image, pixel, dpr),
            ),
          ),
        );
        final play = _play;
        if (play == null || _still) return scene;
        // De dp a celdas.
        void at(void Function(double, double) act, Offset p) =>
            act(p.dx / pixel, p.dy / pixel);
        // Solo el arrastre horizontal: el vertical es de la pantalla. Una vez
        // ganado, el dedo va libre. TalkBack no se entera.
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: (d) => at(play.tap, d.localPosition),
          onHorizontalDragStart: (d) => at(play.start, d.localPosition),
          onHorizontalDragUpdate: (d) => at(play.move, d.localPosition),
          onHorizontalDragEnd: (_) => play.end(),
          onHorizontalDragCancel: play.end,
          child: scene,
        );
      },
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.image, this.pixel, this.dpr) : super(repaint: image);

  final ValueNotifier<_Frame?> image;
  final double pixel, dpr;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = image.value;
    if (frame == null) return;
    final img = frame.image;
    final w = img.width.toDouble(), h = img.height.toDouble();
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, w, h),
      Rect.fromLTWH(0, 0, w * pixel, h * pixel),
      Paint()..filterQuality = FilterQuality.none,
    );
    drawDetails(
      canvas,
      frame.details,
      frame.argb,
      (pixel * dpr).round(),
      unit: 1 / dpr,
    );
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.pixel != pixel || old.dpr != dpr || old.image != image;
}

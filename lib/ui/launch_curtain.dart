import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:flutter/widgets.dart';

import '../scene/dither.dart';
import '../scene/pixel_sweep.dart';

/// Continúa la portada del arranque con su mismo color liso, hasta que la escena está
/// dibujada, y se retira punto a punto hacia arriba. La pantalla empieza vacía
/// y se construye: ni fundidos de Android ni nada a medio cargar.
class LaunchCurtain extends StatefulWidget {
  const LaunchCurtain({super.key, required this.child});

  final Widget child;

  /// El de `launch` en `colors.xml`.
  static const color = Color(0xff231942);

  /// Lo que tarda Android en retirar su portada, del mismo color.
  static const _splash = Duration(milliseconds: 500);

  /// Pase lo que pase, se abre.
  static const _limit = Duration(seconds: 5);

  static final _ready = ValueNotifier(false);

  /// La escena ya se puede enseñar.
  static void open() => _ready.value = true;

  @override
  State<LaunchCurtain> createState() => _LaunchCurtainState();
}

class _LaunchCurtainState extends State<LaunchCurtain>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 62 * PixelSweep.steps),
  );
  Timer? _splash, _limit;
  bool _splashGone = false, _gone = false;

  @override
  void initState() {
    super.initState();
    LaunchCurtain._ready
      ..value = false
      ..addListener(_openIfReady);
    _limit = Timer(LaunchCurtain._limit, LaunchCurtain.open);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _splash = Timer(LaunchCurtain._splash, () {
        _splashGone = true;
        _openIfReady();
      });
    });
  }

  Future<void> _openIfReady() async {
    if (!_splashGone || !LaunchCurtain._ready.value || _sweep.isAnimating) {
      return;
    }
    _limit?.cancel();
    LaunchCurtain._ready.removeListener(_openIfReady);
    if (!MediaQuery.disableAnimationsOf(context)) await _sweep.forward();
    if (mounted) setState(() => _gone = true);
  }

  @override
  void dispose() {
    LaunchCurtain._ready.removeListener(_openIfReady);
    _splash?.cancel();
    _limit?.cancel();
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    textDirection: TextDirection.ltr,
    fit: StackFit.expand,
    children: [
      widget.child,
      if (!_gone)
        IgnorePointer(
          child: CustomPaint(
            key: const ValueKey('portada'),
            painter: _CurtainPainter(
              _sweep,
              MediaQuery.devicePixelRatioOf(context),
            ),
          ),
        ),
    ],
  );
}

class _CurtainPainter extends CustomPainter {
  _CurtainPainter(this.sweep, this.dpr) : super(repaint: sweep);

  final Animation<double> sweep;
  final double dpr;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = LaunchCurtain.color
      ..isAntiAlias = false;
    final done = (sweep.value * PixelSweep.steps).floor() / PixelSweep.steps;
    if (done == 0) {
      canvas.drawRect(Offset.zero & size, paint);
      return;
    }
    // Los mismos puntos que la escena.
    final cell = math.max(1.0, (size.width / 225 * dpr).round() / dpr);
    final columns = (size.width / cell).ceil();
    final rows = (size.height / cell).ceil();
    final points = <double>[];
    var whole = 0;
    for (var y = 0; y < rows; y++) {
      final reach = PixelSweep.reach(done, y, rows);
      if (reach <= 0) {
        whole = y + 1;
        continue;
      }
      if (reach >= 1) break;
      for (var x = 0; x < columns; x++) {
        if (reach > bayerAt(x, y)) continue;
        points
          ..add((x + .5) * cell)
          ..add((y + .5) * cell);
      }
    }
    canvas
      ..drawRect(Rect.fromLTWH(0, 0, size.width, whole * cell), paint)
      ..drawRawPoints(
        PointMode.points,
        Float32List.fromList(points),
        paint
          ..strokeWidth = cell
          ..strokeCap = StrokeCap.square,
      );
  }

  @override
  bool shouldRepaint(_CurtainPainter old) =>
      old.sweep != sweep || old.dpr != dpr;
}

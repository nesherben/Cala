import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../ui/widgets/open_link.dart';
import '../ui/widgets/scene_theme.dart';
import 'coffee_art.dart';

/// Propina voluntaria al autor. No da nada a cambio.
const coffeeUrl = 'https://www.paypal.me/nestor8299';

/// Una taza pequeña con Cala dentro, al final de la pantalla. Lleva a PayPal.
class CoffeeForCala extends StatelessWidget {
  const CoffeeForCala({super.key});

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    final style = pixelText(14, t.soft);
    void open() => openLink(coffeeUrl);
    return Semantics(
      link: true,
      label: tr.coffeeLabel,
      onTap: open,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 8,
            children: [
              // El plato se apoya en la última línea del texto.
              Padding(
                padding: EdgeInsets.only(bottom: _belowLine(context, style)),
                child: const CoffeeCup(),
              ),
              // En dos líneas, a la altura de la versión y la firma, que van enfrente.
              Text(tr.coffee, style: style),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lo que queda de una línea de texto por debajo de donde se apoyan las letras.
double _belowLine(BuildContext context, TextStyle style) {
  final line = TextPainter(
    text: TextSpan(
      text: 'C',
      style: DefaultTextStyle.of(context).style.merge(style),
    ),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final below =
      line.height -
      line.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  line.dispose();
  return below;
}

class CoffeeCup extends StatefulWidget {
  const CoffeeCup({super.key});

  @override
  State<CoffeeCup> createState() => _CoffeeCupState();
}

class _CoffeeCupState extends State<CoffeeCup> {
  /// Ocho imágenes por segundo: basta un temporizador.
  Timer? _timer;
  final _frame = ValueNotifier(0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _frame.value = 0;
      return;
    }
    _timer = Timer.periodic(
      coffeeStep,
      (_) => _frame.value = (_frame.value + 1) % coffeeFrames,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dot = _dotOf(context);
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(coffeeWide * dot, coffeeHigh * dot),
        painter: _CupPainter(_frame, SceneTheme.of(context), dot),
      ),
    );
  }
}

/// Lado de cada medio punto, en píxeles enteros del móvil: así la trama sale pareja.
double _dotOf(BuildContext context) {
  final ratio = MediaQuery.devicePixelRatioOf(context);
  return math.max(1, ratio.round()) / ratio;
}

class _CupPainter extends CustomPainter {
  _CupPainter(this.frame, this.tones, this.dot) : super(repaint: frame);

  final ValueNotifier<int> frame;
  final Tones tones;
  final double dot;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    for (final (j, row) in coffeeFrame(frame.value).indexed) {
      for (var i = 0; i < row.length; i++) {
        final color = switch (row[i]) {
          '#' => tones.text,
          'c' => tones.soft,
          's' || 'd' => tones.mid,
          'k' => tones.dim,
          _ => null,
        };
        if (color == null) continue;
        canvas.drawRect(
          Rect.fromLTWH(i * dot, j * dot, dot, dot),
          paint..color = color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CupPainter old) => old.tones != tones || old.dot != dot;
}

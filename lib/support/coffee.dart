import 'dart:async';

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
            spacing: 8,
            children: [
              const CoffeeCup(),
              // En dos líneas, a la altura de la versión y la firma, que van enfrente.
              Text(tr.coffee, style: pixelText(14, t.soft)),
            ],
          ),
        ),
      ),
    );
  }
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
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: const Size(coffeeWide * _dot, coffeeHigh * _dot),
      painter: _CupPainter(_frame, SceneTheme.of(context)),
    ),
  );
}

const _dot = 2.0;

class _CupPainter extends CustomPainter {
  _CupPainter(this.frame, this.tones) : super(repaint: frame);

  final ValueNotifier<int> frame;
  final Tones tones;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    for (final (j, row) in coffeeFrame(frame.value).indexed) {
      for (var i = 0; i < row.length; i++) {
        final color = switch (row[i]) {
          '#' => tones.text,
          'c' => tones.soft,
          's' || 'd' => tones.mid,
          _ => null,
        };
        if (color == null) continue;
        canvas.drawRect(
          Rect.fromLTWH(i * _dot, j * _dot, _dot, _dot),
          paint..color = color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CupPainter old) => old.tones != tones;
}

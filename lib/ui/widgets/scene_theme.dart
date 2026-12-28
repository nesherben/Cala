import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../scene/scene_colors.dart';
import 'sky_icon.dart';

/// Lleva los colores vivos de la escena a toda la interfaz.
class SceneTheme extends InheritedNotifier<ValueNotifier<SceneColors>> {
  const SceneTheme({super.key, required super.notifier, required super.child});

  static Tones of(BuildContext context) => Tones(
    context.dependOnInheritedWidgetOfExactType<SceneTheme>()!.notifier!.value,
  );

  /// Para llevar los colores a una hoja, que cuelga de otra rama.
  static ValueNotifier<SceneColors> notifierOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SceneTheme>()!.notifier!;
}

extension type Tones(SceneColors c) {
  Color get back => Color(c.argb[0]);
  Color get dim => Color(c.argb[1]);
  Color get mid => Color(c.argb[2]);
  Color get soft => Color(c.soft);
  Color get text => Color(c.argb[4]);
}

/// Texto en la fuente de la aplicación.
TextStyle pixelText(double size, Color color, {bool bold = false}) => TextStyle(
  fontSize: size,
  color: color,
  height: 1.25,
  fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
);

/// Contorno de píxeles para leer un texto sobre cualquier parte de la escena.
List<Shadow> pixelOutline(Color color, {double scale = 1}) => [
  // Más ancho abajo y a la derecha, y macizo: sin muescas en las esquinas.
  for (final x in const [-1.5, 0.0, 1.5, 3.0])
    for (final y in const [-1.5, 0.0, 1.5, 3.0])
      if ((x != 0 || y != 0) && (x - y).abs() < 4)
        Shadow(color: color, offset: Offset(x, y) * scale),
];

/// Lo que mide [text] en una sola línea, con la letra que tenga puesta el móvil.
double lineWidth(BuildContext context, String text, TextStyle style) {
  final line = TextPainter(
    text: TextSpan(
      text: text,
      style: DefaultTextStyle.of(context).style.merge(style),
    ),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = line.width.ceilToDouble();
  line.dispose();
  return width;
}

/// Botones en una fila que va de margen a margen. Si no caben enteros, pasan a otra línea:
/// ninguna palabra se parte.
class PixelRow extends StatelessWidget {
  const PixelRow(this.buttons, {super.key, this.wrap});

  final List<PixelButton> buttons;

  /// Con qué se envuelve cada uno.
  final Widget Function(int, Widget)? wrap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = [for (final b in buttons) b.widthIn(context)];
      final total = wide.fold(8.0 * (buttons.length - 1), (a, w) => a + w);
      final spare = (box.maxWidth - total) / buttons.length;
      final all = [for (final (i, b) in buttons.indexed) wrap?.call(i, b) ?? b];
      if (spare < 0) return Wrap(spacing: 8, runSpacing: 4, children: all);
      return Row(
        spacing: 8,
        children: [
          for (final (i, b) in all.indexed)
            SizedBox(width: wide[i] + spare, child: b),
        ],
      );
    },
  );
}

class PixelButton extends StatelessWidget {
  const PixelButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.framed = false,
    this.filled = false,
    this.tight = false,
    this.shadows,
    this.semanticsLabel,
    this.icon,
  });

  final String label;

  /// Dibujo de 9×9 delante del texto.
  final List<String>? icon;
  final VoidCallback? onPressed;
  final bool framed, filled;

  /// Con menos margen a los lados, para que quepan más en una fila.
  final bool tight;
  final List<Shadow>? shadows;

  /// Lo que lee TalkBack, si el texto solo no se entiende.
  final String? semanticsLabel;

  /// Lo que ocupa con el texto en una línea.
  double widthIn(BuildContext context) => math.max(
    48,
    lineWidth(
          context,
          label,
          pixelText(17, Colors.white).copyWith(fontFamily: 'CalaPixel'),
        ) +
        (icon == null ? 26 : 52) -
        (tight ? 12 : 0),
  );

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    final text = Text(
      label,
      semanticsLabel: semanticsLabel,
      textAlign: TextAlign.center,
    );
    final color = filled
        ? t.back
        : framed || shadows != null
        ? t.text
        : t.soft;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: EdgeInsets.symmetric(horizontal: tight ? 6 : 12, vertical: 8),
        backgroundColor: filled ? t.text : null,
        foregroundColor: color,
        disabledForegroundColor: filled ? t.back : t.soft,
        shape: RoundedRectangleBorder(
          side: framed ? BorderSide(color: t.soft, width: 2) : BorderSide.none,
        ),
        textStyle: pixelText(
          17,
          t.text,
        ).copyWith(fontFamily: 'CalaPixel', shadows: shadows),
      ),
      child: icon == null
          ? text
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                PixelIcon(icon!, color: color, size: 18),
                Flexible(child: text),
              ],
            ),
    );
  }
}

/// Botón cuadrado, con su dibujo de 9×9 encima del texto.
class PixelTile extends StatelessWidget {
  const PixelTile(
    this.label, {
    super.key,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final List<String> icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 76),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        foregroundColor: t.text,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: t.soft, width: 2),
        ),
        textStyle: pixelText(15, t.text).copyWith(fontFamily: 'CalaPixel'),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          PixelIcon(icon, color: t.text, size: 22.5),
          Text(label, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

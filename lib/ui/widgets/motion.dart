import 'package:flutter/material.dart';

/// Lo que dura un movimiento de la interfaz: nada, con «Quitar animaciones».
Duration motion(BuildContext context, [int milliseconds = 220]) => Duration(
  milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : milliseconds,
);

/// Aparece una vez, subiendo un poco. Con [order], unos detrás de otros.
class Appear extends StatelessWidget {
  const Appear({super.key, this.order = 0, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wait = order.clamp(0, 6) * 45, total = wait + 240;
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: motion(context, total),
      curve: Interval(wait / total, 1, curve: Curves.easeOutCubic),
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Cambia un dato por otro con un fundido corto. [value] dice cuándo es otro.
class Swap extends StatelessWidget {
  const Swap(
    this.value, {
    super.key,
    this.alignment = Alignment.topLeft,
    required this.child,
  });

  final Object value;
  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: motion(context, 180),
    transitionBuilder: (child, a) => FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: a.drive(Tween(begin: const Offset(0, .3), end: Offset.zero)),
        child: child,
      ),
    ),
    // Al arrastrar cambia muchas veces seguidas: solo se despide al último.
    layoutBuilder: (now, before) => Stack(
      alignment: alignment,
      children: [
        if (before.isNotEmpty)
          Positioned.fill(
            child: ExcludeSemantics(
              child: OverflowBox(
                minWidth: 0,
                alignment: alignment,
                maxWidth: double.infinity,
                child: before.last,
              ),
            ),
          ),
        ?now,
      ],
    ),
    child: KeyedSubtree(key: ValueKey(value), child: child),
  );
}

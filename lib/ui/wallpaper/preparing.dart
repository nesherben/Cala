import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../domain/scene_mapping.dart';
import '../../domain/sky_kind.dart';
import '../../scene/pet_strip.dart';
import '../../scene/scene_params.dart';
import '../share/share_card.dart';
import '../widgets/motion.dart';
import '../widgets/scene_theme.dart';

/// Mientras se prepara el fondo: la pantalla se oscurece y Cala juega con su ovillo. No deja
/// tocar lo de debajo. Con «Quitar animaciones», quieto.
class Preparing extends StatelessWidget {
  const Preparing(
    this.scene, {
    super.key,
    required this.on,
    required this.child,
  });

  /// De dónde salen la luz y el paisaje.
  final SceneParams scene;
  final bool on;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      child,
      AnimatedSwitcher(
        duration: motion(context, 260),
        child: on ? _Veil(scene) : const SizedBox.shrink(),
      ),
    ],
  );
}

class _Veil extends StatefulWidget {
  const _Veil(this.scene);

  final SceneParams scene;

  @override
  State<_Veil> createState() => _VeilState();
}

class _VeilState extends State<_Veil> with SingleTickerProviderStateMixin {
  /// Una vuelta del juego: al mismo ritmo que en el widget de Cala.
  late final _game = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 170 * petFrames),
  );
  ui.Image? _cat;
  bool _painted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      // Con la zarpa en el ovillo.
      _game.value = 5.5 / petFrames;
    } else if (!_game.isAnimating) {
      _game.repeat();
    }
    if (_painted) return;
    _painted = true;
    _paint(SceneTheme.of(context).soft);
  }

  Future<void> _paint(Color rim) async {
    // Siempre con buen tiempo: ni paraguas ni rayos que le quiten el juego.
    final calm = dreamScene(widget.scene.bare, sky: SkyKind.clear);
    final strip = petStrip(
      SceneState()..advance(calm, snap: true),
      moods: const [PetMood.yarn],
    );
    _round(strip, rim);
    final image = await pixelImage(strip, petSheet.$1, petHeight);
    if (!mounted) return image.dispose();
    setState(() => _cat = image);
  }

  /// Deja de cada imagen una ventana de esquinas redondas, con su marco. Más cuadrada que
  /// un círculo: el ovillo rueda por la esquina.
  static void _round(Uint32List strip, Color rim) {
    int byte(double v) => (v * 255).round();
    final ink = 0xff000000 | byte(rim.b) << 16 | byte(rim.g) << 8 | byte(rim.r);
    const half = petWidth ~/ 4, inner = half - 1.2;
    for (var y = 0; y < petHeight; y++) {
      for (var x = 0; x < petSheet.$1; x++) {
        // A puntos enteros, como el dibujo.
        final dx = x % petWidth ~/ 2 + .5 - half;
        final dy = (y - _top) ~/ 2 + .5 - half;
        final far = dx * dx * dx * dx + dy * dy * dy * dy;
        final p = y * petSheet.$1 + x;
        if (y < _top || far > half * half * half * half) {
          strip[p] = 0;
        } else if (far > inner * inner * inner * inner) {
          strip[p] = ink;
        }
      }
    }
  }

  /// Donde empieza la ventana, para que Cala quede en medio.
  static const _top = 30;

  @override
  void dispose() {
    _game.dispose();
    _cat?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    final dots = MediaQuery.devicePixelRatioOf(context);
    // Un icono pequeño; cada punto, un número entero de píxeles del móvil.
    const points = petWidth ~/ 2;
    final side = (72 * dots / points).round().clamp(1, 12) * points / dots;
    final style = pixelText(14, t.text, bold: true);
    return Semantics(
      liveRegion: true,
      label: tr.wallpaperBusy,
      excludeSemantics: true,
      child: AbsorbPointer(
        child: ColoredBox(
          color: Colors.black.withValues(alpha: .55),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    size: Size.square(side),
                    painter: _CatPainter(_cat, _game),
                  ),
                ),
                AnimatedBuilder(
                  animation: _game,
                  builder: (_, _) {
                    // Uno, dos, tres; los que faltan guardan su sitio.
                    final n = MediaQuery.disableAnimationsOf(context)
                        ? 3
                        : (_game.value * 4).floor() % 4;
                    return Text.rich(
                      TextSpan(
                        text: tr.wallpaperBusy,
                        children: [
                          TextSpan(text: '.' * n),
                          TextSpan(
                            text: '.' * (3 - n),
                            style: const TextStyle(color: Colors.transparent),
                          ),
                        ],
                      ),
                      style: style,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CatPainter extends CustomPainter {
  _CatPainter(this.cat, this.game) : super(repaint: game);

  final ui.Image? cat;
  final Animation<double> game;

  @override
  void paint(Canvas canvas, Size size) {
    final cat = this.cat;
    if (cat == null) return;
    const side = petWidth * 1.0;
    final i = (game.value * petFrames).floor() % petFrames;
    canvas.drawImageRect(
      cat,
      Rect.fromLTWH(i * side, _VeilState._top * 1.0, side, side),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(_CatPainter old) => old.cat != cat;
}

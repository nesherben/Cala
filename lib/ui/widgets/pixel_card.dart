import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../scene/bitmaps.dart';
import 'motion.dart';
import 'scene_theme.dart';
import 'sky_icon.dart';

/// Recuadro con un dibujo, un título y algo debajo.
class PixelCard extends StatelessWidget {
  const PixelCard({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
    this.text,
    this.child,
  });

  final List<String> icon;
  final String title;

  /// A la derecha del título.
  final Widget? trailing;
  final String? text;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    // Con la letra muy grande, el sitio del dibujo es para el título: si no, se parte.
    final roomy = MediaQuery.textScalerOf(context).scale(10) < 17;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(border: Border.all(color: t.mid, width: 2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [
              if (roomy)
                Container(
                  color: t.dim,
                  padding: const EdgeInsets.all(8),
                  child: PixelIcon(icon, color: t.text),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: pixelText(18, t.text, bold: true)),
                    if (text case final s?)
                      Text(s, style: pixelText(15, t.soft)),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          _Unfold(child: child),
        ],
      ),
    );
  }
}

/// Lo de dentro se abre y se cierra creciendo.
class _Unfold extends StatelessWidget {
  const _Unfold({required this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final body = child == null
        ? const SizedBox(width: double.infinity)
        : Padding(padding: const EdgeInsets.only(top: 10), child: child);
    if (MediaQuery.disableAnimationsOf(context)) return body;
    return AnimatedSize(
      duration: motion(context),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: body,
    );
  }
}

/// Lo importante a la vista, y el resto al tocar.
class PixelDetails extends StatefulWidget {
  const PixelDetails({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    required this.details,
  });

  final List<String> icon;
  final String title, text, details;

  @override
  State<PixelDetails> createState() => _PixelDetailsState();
}

class _PixelDetailsState extends State<PixelDetails> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        expanded: _open,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _open = !_open),
          child: PixelCard(
            icon: widget.icon,
            title: widget.title,
            text: widget.text,
            trailing: AnimatedRotation(
              turns: _open ? .5 : 0,
              duration: motion(context),
              child: PixelIcon(downBitmap, color: t.soft, size: 18),
            ),
            child: _open
                ? Text(widget.details, style: pixelText(16, t.text))
                : null,
          ),
        ),
      ),
    );
  }
}

/// Lo que Cala no tiene: el dibujo, con un aspa.
class PixelNone extends StatelessWidget {
  const PixelNone(this.items, {super.key});

  final List<(List<String>, String)> items;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    final tiles = [
      for (final (icon, name) in items)
        Semantics(
          label: tr.without(name),
          excludeSemantics: true,
          child: Container(
            color: t.dim,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Column(
              spacing: 6,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    PixelIcon(icon, color: t.soft, size: 36),
                    Positioned(
                      right: -12,
                      bottom: -4,
                      child: ColoredBox(
                        color: t.back,
                        child: PixelIcon(crossBitmap, color: t.text, size: 18),
                      ),
                    ),
                  ],
                ),
                Text(
                  tr.without(name),
                  textAlign: TextAlign.center,
                  style: pixelText(15, t.text),
                ),
              ],
            ),
          ),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: large
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: tiles,
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [for (final w in tiles) Expanded(child: w)],
              ),
            ),
    );
  }
}

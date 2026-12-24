import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../widgets/scene_theme.dart';

/// Lo que hace el gato de la barra.
enum CatPace { running, sitting, falling }

/// Barra de descarga: el gato corre por ella, y lo recorrido queda claro. Sin conexión se
/// sienta a esperar; al cancelar, la barra se vacía bajo sus patas y se cae.
class CatProgress extends StatefulWidget {
  const CatProgress({super.key, required this.progress, required this.pace});

  /// Lo que tarda en desaparecer al caerse.
  static const fall = Duration(milliseconds: 950);

  final double progress;
  final CatPace pace;

  @override
  State<CatProgress> createState() => _CatProgressState();
}

class _CatProgressState extends State<CatProgress> {
  static const _step = Duration(milliseconds: 80);

  /// Un temporizador y no un `Ticker`: bastan doce imágenes por segundo.
  Timer? _timer;
  late double _shown = widget.progress;
  int _frame = 0, _fell = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(CatProgress old) {
    super.didUpdateWidget(old);
    if (widget.pace == CatPace.falling && old.pace != CatPace.falling) {
      _fell = 0;
    }
    _run();
  }

  void _run() {
    _timer?.cancel();
    final still =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled;
    if (still) {
      _shown = widget.progress;
    } else if (widget.pace != CatPace.sitting) {
      _timer = Timer.periodic(_step, (_) => setState(_advance));
    }
  }

  void _advance() {
    _frame++;
    if (widget.pace == CatPace.falling) {
      _fell++;
    } else {
      // El dato llega una vez por segundo: entre medias, sigue corriendo.
      _shown += (widget.progress - _shown) * .12;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return CustomPaint(
      size: const Size(double.infinity, CatPainter.height),
      painter: CatPainter(
        progress: _shown.clamp(0, 1),
        pace: widget.pace,
        frame: _frame,
        fallen: widget.pace == CatPace.falling
            ? _fell * _step.inMilliseconds / 1000
            : 0,
        cat: t.text,
        done: t.soft,
        rest: t.dim,
      ),
    );
  }
}

class CatPainter extends CustomPainter {
  CatPainter({
    required this.progress,
    required this.pace,
    required this.frame,
    required this.fallen,
    required this.cat,
    required this.done,
    required this.rest,
  });

  static const _dot = 2.0, _bar = 4.0;
  static const height = 9 * _dot + _bar;

  /// [fallen]: segundos que lleva cayendo.
  final double progress, fallen;
  final CatPace pace;
  final int frame;
  final Color cat, done, rest;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    double snap(double v) => (v / _dot).round() * _dot;
    final falling = pace == CatPace.falling;
    final across = 18 * _dot, room = size.width - across;
    final left = snap(room * progress);
    // Al cancelar, lo andado se recoge hacia el principio.
    final filled = snap(
      (left + across * .6) * (falling ? math.max(0, 1 - fallen / .35) : 1),
    );
    final top = size.height - _bar;
    canvas
      ..drawRect(Rect.fromLTWH(0, top, size.width, _bar), paint..color = rest)
      ..drawRect(Rect.fromLTWH(0, top, filled, _bar), paint..color = done);

    final rows = switch (pace) {
      CatPace.sitting => catSitting,
      // Al caer patalea.
      CatPace.falling => catRun[frame.isEven ? 0 : 2],
      CatPace.running => catRun[frame % 4],
    };
    var x = left, y = 0.0, turns = 0;
    if (falling) {
      // Un respingo y abajo, dando vueltas.
      x += snap(fallen * 26);
      y = snap(-95 * fallen + 300 * fallen * fallen);
      turns = (fallen * 5).floor();
    }
    paint.color = cat;
    canvas
      ..save()
      ..translate(x + across / 2, y + 9 * _dot / 2);
    canvas.rotate(turns * math.pi / 2);
    canvas.translate(-across / 2, -9 * _dot / 2);
    for (var j = 0; j < rows.length; j++) {
      for (var i = 0; i < rows[j].length; i++) {
        if (rows[j][i] != '#') continue;
        canvas.drawRect(Rect.fromLTWH(i * _dot, j * _dot, _dot, _dot), paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CatPainter old) =>
      old.progress != progress ||
      old.pace != pace ||
      old.frame != frame ||
      old.fallen != fallen ||
      old.cat != cat ||
      old.done != done ||
      old.rest != rest;
}

/// El galope, hacia la derecha: estirado, recogiendo, encogido e impulso.
const catRun = [
  [
    '#...........#...#.',
    '#...........#####.',
    '.#..........##.##.',
    '..###############.',
    '..##############..',
    '..###########.....',
    '.###......####....',
    '##..........###...',
    '#.............##..',
  ],
  [
    '.##.........#...#.',
    '#...........#####.',
    '#...####....##.##.',
    '.################.',
    '..##############..',
    '...##########.....',
    '...###...###......',
    '....##.....##.....',
    '.....#......#.....',
  ],
  [
    '.#..........#...#.',
    '#...........#####.',
    '#..#######..##.##.',
    '.################.',
    '..##############..',
    '...##########.....',
    '....###.###.......',
    '......####........',
    '.....##..#........',
  ],
  [
    '##..........#...#.',
    '..#.........#####.',
    '..#..####...##.##.',
    '..###############.',
    '..##############..',
    '..###########.....',
    '..###....###......',
    '.##.......##......',
    '.#.........##.....',
  ],
];

/// Sentado, esperando a que vuelva la conexión.
const catSitting = [
  '........#...#.....',
  '........#####.....',
  '........##.##.....',
  '........#####.....',
  '.##......###......',
  '#.......####......',
  '#......#####......',
  '#.....######......',
  '.###########......',
];

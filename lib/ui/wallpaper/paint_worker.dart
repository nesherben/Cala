import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/wallpaper.dart';
import '../../scene/detail.dart';
import '../../scene/lcd.dart';
import '../../scene/scene_colors.dart';
import '../../scene/scene_engine.dart';
import '../../scene/scene_params.dart';
import '../../scene/snapshot.dart';
import '../../scene/wallpaper_motion.dart';

/// Lo que se pide: el fondo entero, su imagen siguiente en movimiento, `dt` segundos
/// después, o un dibujo suelto en pequeño.
enum _Kind { still, motion, small }

typedef _Job = ({
  int id,
  _Kind kind,
  SceneParams scene,
  int width,
  int height,
  double dt,
  bool lcd,
});

/// Puntos en RGBA, lo que va encima más fino y los cinco colores.
typedef Painted = ({
  Uint32List pixels,
  int width,
  int height,
  List<Detail> details,
  List<int> argb,
});

final paintWorkerProvider = Provider.autoDispose<PaintWorker>((ref) {
  final worker = PaintWorker();
  ref.onDispose(worker.close);
  return worker;
});

/// Dibuja las vistas previas del fondo en otro isolate: una escena entera tarda más que un
/// fotograma y la pantalla daba tirones al elegir. Vive lo que la pantalla que lo usa.
class PaintWorker {
  final _waiting = <int, Completer<Painted>>{};
  final _answers = RawReceivePort();
  late final Future<SendPort> _port = _open();
  Isolate? _isolate;
  bool _closed = false;
  int _last = 0;

  /// El fondo entero, quieto.
  Future<Painted> still(SceneParams scene, WallpaperInfo info) => _ask(
    _Kind.still,
    scene,
    _cells(info.width, info),
    _cells(info.height, info),
  );

  /// La imagen siguiente del fondo en movimiento, [dt] segundos después; con 0, se empieza
  /// de nuevo. Solo lleva uno a la vez.
  Future<Painted> next(SceneParams scene, WallpaperInfo info, double dt) =>
      _ask(
        _Kind.motion,
        scene,
        _cells(info.width, info),
        _cells(info.height, info),
        dt,
      );

  /// La escena sola, en pequeño.
  Future<Painted> small(SceneParams scene, int width, int height) =>
      _ask(_Kind.small, scene, width, height);

  void close() {
    _closed = true;
    _isolate?.kill(priority: Isolate.immediate);
    _answers.close();
    // Quien espere ya no está en pantalla.
    _waiting.clear();
  }

  static int _cells(int pixels, WallpaperInfo info) =>
      (pixels + info.cell - 1) ~/ info.cell;

  Future<Painted> _ask(
    _Kind kind,
    SceneParams scene,
    int width,
    int height, [
    double dt = 0,
  ]) async {
    final port = await _port;
    final id = ++_last, done = _waiting[id] = Completer<Painted>();
    port.send((
      id: id,
      kind: kind,
      scene: scene,
      width: width,
      height: height,
      dt: dt,
      lcd: lcd,
    ));
    return done.future;
  }

  Future<SendPort> _open() async {
    final ready = Completer<SendPort>();
    _answers.handler = (Object? message) {
      if (message is SendPort) return ready.complete(message);
      final (id, painted) = message! as (int, Painted);
      _waiting.remove(id)?.complete(painted);
    };
    final isolate = await Isolate.spawn(
      _work,
      _answers.sendPort,
      debugName: 'fondo',
    );
    if (_closed) isolate.kill(priority: Isolate.immediate);
    _isolate = isolate;
    return ready.future;
  }
}

void _work(SendPort answers) {
  final jobs = RawReceivePort();
  final painter = _Painter();
  jobs.handler = (Object? job) {
    job as _Job;
    answers.send((job.id, painter.paint(job)));
  };
  answers.send(jobs.sendPort);
}

class _Painter {
  /// Los últimos fondos, uno por paisaje: al mover la hora, la tierra ya está hecha.
  final _engines = <Object, SceneEngine>{};
  static const _kept = 3;

  WallpaperMotion? _motion;

  Painted paint(_Job job) {
    lcd = job.lcd;
    final (:kind, :scene, :width, :height, :dt, id: _, lcd: _) = job;
    switch (kind) {
      case _Kind.motion:
        var motion = _motion;
        if (dt == 0 ||
            motion == null ||
            motion.width != width ||
            motion.height != height) {
          motion = _motion = WallpaperMotion(width, height);
        }
        final (:pixels, :details, :colors) = motion.step(scene, dt);
        return (
          pixels: pixels,
          width: width,
          height: height,
          details: details,
          argb: colors.argb,
        );
      case _Kind.still:
        final key = (width, height, scene.land);
        final engine =
            _engines.remove(key) ?? SceneEngine(width, wallpaperRows(height));
        _engines[key] = engine;
        if (_engines.length > _kept) _engines.remove(_engines.keys.first);
        final colors = SceneColors(paintSnapshot(engine, scene));
        return (
          pixels: wallpaperPixels(engine, height, colors),
          width: width,
          height: height,
          details: [...engine.details],
          argb: colors.argb,
        );
      case _Kind.small:
        final engine = SceneEngine(width, height);
        final colors = SceneColors(paintSnapshot(engine, scene));
        return (
          pixels: engine.pixels,
          width: width,
          height: height,
          details: const [],
          argb: colors.argb,
        );
    }
  }
}

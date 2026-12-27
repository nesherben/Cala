import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../../domain/sky_kind.dart';
import '../../scene/bitmaps.dart';
import '../../scene/scene_params.dart';

/// Luz del cielo a una hora: 0 de noche, 1 de día. Cambia a lo largo de tres horas,
/// con la mitad justo al amanecer y al anochecer.
double daylight(double hour, SceneParams s) =>
    smoothstep(s.sunrise - 1.5, s.sunrise + 1.5, hour) *
    (1 - smoothstep(s.sunset - 1.5, s.sunset + 1.5, hour));

/// Qué astro hay a una hora y qué parte de su camino lleva, de 0 a 1.
({bool moon, double way}) orbAt(double hour, SceneParams s) {
  final length = s.sunset - s.sunrise;
  if (length >= 24) return (moon: false, way: hour / 24);
  if (length <= 0) return (moon: true, way: (hour / 24 + .5) % 1);
  if (hour >= s.sunrise && hour <= s.sunset) {
    return (moon: false, way: (hour - s.sunrise) / length);
  }
  return (moon: true, way: ((hour - s.sunset) % 24) / (24 - length));
}

/// La parte iluminada de la luna en una cuadrícula de [size] puntos.
bool moonLit(int x, int y, int size, double phase) {
  final r = size / 2, dx = x + .5 - r, dy = y + .5 - r;
  final half = math.sqrt(math.max(0, r * r - dy * dy));
  if (dx.abs() > half) return false;
  final edge = math.cos(2 * math.pi * phase) * half;
  return phase < .5 ? dx > edge : dx < -edge;
}

const _dot = 2.0;
const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

/// El cielo de todo el día en trama. Los puntos se calculan una vez y se pintan muchas.
class TimelineSky {
  /// [hourAt] da la hora de cada punto a lo ancho.
  TimelineSky(this.size, this.scene, double Function(double x) hourAt) {
    final columns = size.width ~/ _dot, rows = size.height ~/ _dot;
    final day = <double>[], stars = <double>[];
    for (var i = 0; i < columns; i++) {
      final x = (i + .5) * _dot, light = daylight(hourAt(x), scene);
      for (var j = 0; j < rows; j++) {
        // El horizonte aclara antes y oscurece después, y de día brilla más.
        final low = j / rows;
        final tone = (light * 1.7 - .7 * (1 - low)) * (.5 + .5 * low);
        if (tone > (_bayer[(j & 3) * 4 + (i & 3)] + .5) / 16) {
          day
            ..add(x)
            ..add((j + .5) * _dot);
        } else if (light < .1 && low < .45 && (i * 31 + j * 57) % 211 == 0) {
          stars
            ..add(x)
            ..add((j + .5) * _dot);
        }
      }
    }
    _day = Float32List.fromList(day);
    _stars = Float32List.fromList(stars);
  }

  final Size size;
  final SceneParams scene;
  late final Float32List _day, _stars;

  /// Si vale para esas medidas y ese día.
  bool fits(Size size, SceneParams s) =>
      size == this.size &&
      s.sunrise == scene.sunrise &&
      s.sunset == scene.sunset;

  void paint(Canvas canvas, {required Color day, required Color star}) {
    for (final (points, color) in [(_day, day), (_stars, star)]) {
      canvas.drawRawPoints(
        PointMode.points,
        points,
        Paint()
          ..color = color
          ..strokeWidth = _dot
          ..strokeCap = StrokeCap.square
          ..isAntiAlias = false,
      );
    }
  }
}

const _craters = {(3, 2), (2, 4), (5, 5), (6, 3), (4, 6)};

bool _disc(int x, int y) => (x - 4) * (x - 4) + (y - 4) * (y - 4) <= 18;

/// La luna de 9×9 puntos con su fase, sus mares y la parte en sombra.
void paintMoon(
  Canvas canvas,
  Offset at,
  double dot,
  double phase, {
  required Color light,
  required Color shade,
}) {
  final paint = Paint()..isAntiAlias = false;
  for (var y = 0; y < 9; y++) {
    for (var x = 0; x < 9; x++) {
      if (!_disc(x, y)) continue;
      final lit = !_craters.contains((x, y)) && moonLit(x, y, 9, phase);
      paint.color = lit ? light : shade;
      canvas.drawRect(
        Rect.fromLTWH(at.dx + x * dot, at.dy + y * dot, dot, dot),
        paint,
      );
    }
  }
}

/// El sol o la luna de la hora elegida: sale, sube y se pone sobre [center].
void paintTimelineOrb(
  Canvas canvas,
  double width,
  double center,
  double hour,
  SceneParams scene, {
  required double low,
  required Color light,
  required Color shade,
  required Color back,
}) {
  final (:moon, :way) = orbAt(hour, scene);
  const size = 9 * _dot;
  final left = (center - size / 2).clamp(0.0, width - size).roundToDouble();
  final top = (low * (1 - math.sin(way * math.pi))).roundToDouble();
  final paint = Paint()..isAntiAlias = false;
  void dots(bool Function(int x, int y) on, Color color, [double grow = 0]) {
    paint.color = color;
    for (var y = 0; y < 9; y++) {
      for (var x = 0; x < 9; x++) {
        if (!on(x, y)) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            left + x * _dot,
            top + y * _dot,
            _dot,
            _dot,
          ).inflate(grow),
          paint,
        );
      }
    }
  }

  if (moon) {
    dots(_disc, back, _dot);
    paintMoon(
      canvas,
      Offset(left, top),
      _dot,
      scene.moonPhase ?? .8,
      light: light,
      shade: shade,
    );
  } else {
    final sun = skyBitmaps[SkyKind.clear]!;
    bool on(int x, int y) => sun[y][x] == '#';
    dots(on, back, _dot);
    dots(on, light);
  }
}

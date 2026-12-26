import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/landscape.dart';
import 'scene_params.dart';
import 'tone_buffer.dart';

/// Con qué se pinta en un [ReliefMap]: tono a oscuras, hacia dónde mira la superficie y,
/// si es una luz, cuándo se enciende.
typedef Surface = ({
  double dark,
  double nx,
  double ny,
  double lamp,
  double lit,
});

/// La luz del momento. [x] e [y] son la posición del sol o la luna y [power], su fuerza;
/// [night] y [lamps] van de 0 a 1.
typedef Light = ({
  double x,
  double y,
  double power,
  double night,
  double lamps,
});

/// Lo que la luz suma al tono de un punto que mira hacia ([nx], [ny]). La usan el mapa de
/// normales y lo que se mueve, que calcula su normal en cada fotograma. [span] es el
/// ancho del paisaje.
@pragma('vm:prefer-inline')
double relight(
  Light light,
  double x,
  double y,
  double nx,
  double ny,
  double span,
) {
  // Que la luz venga también de delante evita saltos al pasar por encima.
  final front = span * .25;
  final dx = light.x - x, dy = y - light.y;
  final near = light.power / math.sqrt(dx * dx + dy * dy + front * front);
  // Cuanto menos sol, más manda la claridad que cae del cielo.
  final sky = .25 + .45 * (1 - light.power);
  return ((nx * dx + ny * dy) * near + ny * sky) * lerp(1, .6, light.night);
}

/// Una planta: dónde nace, su alto y cuánto cede al viento.
typedef Plant = ({double x, double base, double size, double give});

/// Lo que hay en un punto del suelo: nada que se mueva, hierba o agua.
enum Cover { still, grass, water }

/// Mapa de normales en píxeles. Cada punto guarda su tono de día ([tones]) y de noche, y
/// hacia dónde mira: [_nx] a la derecha y [_ny] hacia arriba, tanto más cuanto más
/// inclinado. Se dibuja una sola vez; [shade] lo ilumina después desde cualquier sitio,
/// así que con el sol cambia la luz pero nunca la forma.
class ReliefMap extends ToneBuffer {
  ReliefMap(super.width, super.height, {super.round, super.land})
    : _dark = Float32List(width * height),
      _nx = Float32List(width * height),
      _ny = Float32List(width * height),
      _lamp = Float32List(width * height),
      _lit = Float32List(width * height) {
    // Donde no hay nada queda negativo.
    tones.fillRange(0, tones.length, -1);
  }

  static const Surface plain = (dark: 0, nx: 0, ny: 0, lamp: 0, lit: 0);

  final Float32List _dark, _nx, _ny, _lamp, _lit;

  /// Lo que se está pintando.
  Surface surface = plain;

  /// Qué suelo se está pintando.
  Cover cover = Cover.still;
  late final _cover = Uint8List(width * height);

  /// Las plantas van aparte, para que el viento las mueva sin dejar huecos detrás.
  final List<Plant> plants = [];
  ReliefMap? _green;
  late final _owner = Int16List(width * height);
  int _plant = -1;

  /// Todo lo que pinte [draw] es una planta.
  void grow(Plant plant, void Function() draw) {
    _green ??= ReliefMap(width, height, round: round, land: land);
    plants.add(plant);
    _plant = plants.length - 1;
    draw();
    _plant = -1;
  }

  ReliefMap? get green => _green;

  /// De qué planta es el punto [p] de [green].
  int ownerOf(int p) => _owner[p];
  Cover coverOf(int p) => Cover.values[_cover[p]];

  @override
  void set(int p, double tone) {
    final green = _green;
    if (_plant >= 0) {
      green!
        ..surface = surface
        ..set(p, tone);
      _owner[p] = _plant;
      return;
    }
    // Lo que se pinta después tapa a la planta.
    if (green != null) green.tones[p] = -1;
    if (land.kind != LandKind.cove) _cover[p] = cover.index;
    tones[p] = tone;
    final s = surface;
    _dark[p] = s.dark;
    _nx[p] = s.nx;
    _ny[p] = s.ny;
    _lamp[p] = s.lamp;
    _lit[p] = s.lit;
  }

  /// Repite en ([x], [y]) lo que hay en ([x], [from]): el terreno que tapa el pie de algo.
  void bury(int x, int y, int from) {
    if (x < 0 || x >= width || y < 0 || from >= horizon) return;
    final p = y * width + x, q = from * width + x;
    if (tones[q] < 0) return;
    tones[p] = tones[q];
    _dark[p] = _dark[q];
    _nx[p] = _nx[q];
    _ny[p] = _ny[q];
    _lamp[p] = _lit[p] = 0;
  }

  /// Oscurece lo que ya hay en ([x], [y]).
  void dim(int x, int y, double amount) {
    if (x < 0 || x >= width || y < 0 || y >= horizon) return;
    final p = y * width + x;
    if (tones[p] < 0) return;
    tones[p] *= 1 - amount;
    _dark[p] *= 1 - amount;
  }

  /// Deja en [out] los tonos con esa luz, y negativo donde no hay nada.
  void shade(Light light, Float32List out) {
    final Light(:night, :lamps) = light;
    final wide = span;
    for (var y = 0; y < horizon; y++) {
      final row = y * width;
      for (var x = 0; x < width; x++) {
        final p = row + x, day = tones[p];
        if (day < 0) {
          out[p] = -1;
          continue;
        }
        if (_lamp[p] > 0 && lamps > _lamp[p]) {
          out[p] = _lit[p];
          continue;
        }
        var tone = day + (_dark[p] - day) * night;
        final nx = _nx[p], ny = _ny[p];
        if (nx != 0 || ny != 0) {
          tone += relight(light, x.toDouble(), y.toDouble(), nx, ny, wide);
        }
        out[p] = tone < .03
            ? .03
            : tone > 1
            ? 1
            : tone;
      }
    }
  }
}

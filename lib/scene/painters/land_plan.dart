import '../../domain/landscape.dart';
import '../noise.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';

/// Altura del acantilado sobre el horizonte en cada columna, en píxeles.
double cliffHeight(ToneBuffer b, Noise noise, double x) {
  final t = x / b.span;
  switch (b.land.kind) {
    case LandKind.cove:
      break;
    case LandKind.city:
      // Un muelle llano.
      return 6 * b.unit * smoothstep(.45, .465, t);
    case LandKind.mountain:
      final rise =
          smoothstep(.45, .53, t) * .045 +
          smoothstep(.6, .66, t) * .04 +
          smoothstep(.74, .8, t) * .035 +
          smoothstep(.86, 1, t) * .06;
      return b.height * rise +
          (noise.soft(x * 1.2 / b.unit, 70) - .5) * 3 * b.unit;
    case LandKind.desert:
      final rise =
          smoothstep(.42, .6, t) * .04 +
          smoothstep(.6, .74, t) * .025 +
          smoothstep(.78, .9, t) * .05;
      return b.height * rise;
    case LandKind.tropic:
      return b.height *
          (smoothstep(.41, .56, t) * .022 + smoothstep(.7, .9, t) * .03);
    case LandKind.savanna:
      return b.height *
          (smoothstep(.42, .52, t) * .025 +
              smoothstep(.6, .72, t) * .02 +
              smoothstep(.8, .92, t) * .03);
    case LandKind.ice:
      return b.height *
              (smoothstep(.43, .5, t) * .03 +
                  smoothstep(.6, .7, t) * .025 +
                  smoothstep(.78, .92, t) * .05) +
          (noise.soft(x * .8 / b.unit, 70) - .5) * 3 * b.unit;
    case LandKind.rice:
      return b.height *
          (smoothstep(.43, .5, t) * .045 +
              smoothstep(.6, .64, t) * .045 +
              smoothstep(.74, .78, t) * .04 +
              smoothstep(.83, .87, t) * .04);
    case LandKind.vineyard:
      return b.height *
              (smoothstep(.42, .58, t) * .035 +
                  smoothstep(.6, .74, t) * .035 +
                  smoothstep(.76, .87, t) * .05) +
          (noise.soft(x * .8 / b.unit, 70) - .5) * 2 * b.unit;
    case LandKind.forest:
      return b.height *
              (smoothstep(.43, .5, t) * .025 +
                  smoothstep(.6, .68, t) * .025 +
                  smoothstep(.78, .92, t) * .045) +
          (noise.soft(x * 1.2 / b.unit, 70) - .5) * 3 * b.unit;
    case LandKind.atlantic:
      return b.height *
              (smoothstep(.45, .485, t) * .075 +
                  smoothstep(.6, .66, t) * .035 +
                  smoothstep(.74, .84, t) * .05) +
          (noise.soft(x * 1.4 / b.unit, 70) - .5) * 3 * b.unit;
    case LandKind.steppe:
      return b.height *
          (smoothstep(.42, .56, t) * .03 +
              smoothstep(.6, .74, t) * .02 +
              smoothstep(.78, .95, t) * .035);
    case LandKind.plateau:
      return b.height *
          (smoothstep(.42, .55, t) * .03 +
              smoothstep(.6, .72, t) * .03 +
              smoothstep(.78, .88, t) * .04);
    case LandKind.canals:
      return 5 * b.unit * smoothstep(.45, .465, t);
    case LandKind.jungle:
      final rise =
          smoothstep(.43, .5, t) * .022 + smoothstep(.76, .9, t) * .045;
      return b.height * rise;
    case LandKind.north:
      final rise =
          smoothstep(.45, .5, t) * .03 +
          smoothstep(.6, .66, t) * .035 +
          smoothstep(.78, .85, t) * .05;
      return b.height * rise +
          (noise.soft(x * 1.6 / b.unit, 70) - .5) * 3 * b.unit;
    case LandKind.country:
      final rise =
          smoothstep(.42, .56, t) * .035 +
          smoothstep(.6, .72, t) * .02 +
          smoothstep(.78, .87, t) * .075;
      return b.height * rise +
          (noise.soft(x * .8 / b.unit, 70) - .5) * 2 * b.unit;
  }
  // En bancales: tramos llanos, donde caben las casas, y escalones entre ellos.
  final rise =
      smoothstep(.47, .505, t) * .062 +
      smoothstep(.605, .632, t) * .068 +
      smoothstep(.728, .752, t) * .066 +
      smoothstep(.838, .862, t) * .064;
  final rough = noise.soft(x * 1.6 / b.unit, 70) - .5;
  return b.height * rise + rough * 3 * b.unit * smoothstep(.47, .56, t);
}

/// Fila del suelo en la columna [x].
double ground(ToneBuffer b, Noise noise, double x) =>
    b.horizon - cliffHeight(b, noise, x);

typedef House = ((double, double, double, double, int), bool);

/// Las casas de la cala: sitio, bajada, ancho, alto y forma, y si salen también en los formatos
/// pequeños. La de atrás de cada bancal asoma por encima, entre las otras dos.
const villageHouses = <House>[
  ((.545, -3, 12, 12, 0), false),
  ((.512, 4, 13, 10, 1), true),
  ((.578, 4, 12, 9, 1), false),
  ((.672, -3, 12, 12, 1), false),
  ((.637, 4, 14, 10, 0), true),
  ((.7, 4, 12, 9, 1), false),
  ((.814, 4, 12, 10, 0), true),
];

/// Las del muelle de la ciudad: de vecinos, más altas y seguidas.
const _townHouses = <House>[
  ((.55, -2, 13, 22, 4), false),
  ((.512, 1, 12, 15, 3), true),
  ((.585, 1, 13, 18, 3), false),
  ((.7, -2, 14, 25, 4), false),
  ((.662, 1, 13, 16, 3), true),
  ((.74, 1, 13, 19, 3), false),
  ((.795, 1, 13, 21, 4), true),
];

/// Las de los canales: estrechas, altas y pegadas.
const _canalHouses = <House>[
  ((.47, 1, 10, 17, 10), true),
  ((.512, 1, 10, 21, 10), false),
  ((.554, 1, 11, 16, 10), true),
  ((.655, 1, 10, 20, 10), true),
  ((.697, 1, 11, 16, 10), false),
  ((.743, 1, 10, 22, 10), true),
  ((.785, 1, 10, 17, 10), false),
];

/// Qué casas hay en cada paisaje. En los pueblos, más cuanta más gente.
List<House> housesOf(Landscape land) => switch (land.kind) {
  LandKind.cove => villageHouses,
  LandKind.city => _townHouses,
  LandKind.mountain => _someOf(land, (i) => i % 3 == 1 ? 0 : 2),
  LandKind.country => _someOf(land, (i) => i.isEven ? 1 : 0),
  LandKind.desert => _someOf(land, (_) => 5),
  LandKind.jungle => _someOf(land, (_) => 6),
  LandKind.north => _someOf(land, (_) => 7),
  LandKind.tropic => _someOf(land, (_) => 6),
  LandKind.savanna => _someOf(land, (_) => 8),
  LandKind.rice => _someOf(land, (i) => i.isEven ? 6 : 1),
  LandKind.vineyard => _someOf(land, (i) => i.isEven ? 1 : 0),
  LandKind.forest => _someOf(land, (_) => 7),
  LandKind.atlantic => _someOf(land, (_) => 1),
  LandKind.steppe => _someOf(land, (_) => 9),
  LandKind.plateau => _someOf(land, (_) => 5),
  LandKind.canals => _canalHouses,
  // Allí vive poca gente.
  LandKind.ice => _someOf(const Landscape(LandKind.ice, size: 0), (_) => 7),
};

List<House> _someOf(Landscape land, int Function(int) shape) {
  const first = [1, 4, 6, 0, 3, 2, 5];
  final count = const [4, 5, 7, 7][land.size];
  final stay = first.take(count).toSet();
  return [
    for (final (i, ((at, drop, w, h, _), always)) in villageHouses.indexed)
      if (stay.contains(i)) ((at, drop, w, h, shape(i)), always),
  ];
}

/// Si la casa lleva chimenea.
bool hasChimney(int kind) => const {0, 2, 4, 7, 9}.contains(kind);

/// Filas que sube el tejado por cada escalón: en el norte, el doble.
int gableSteep(int kind) => kind == 7 ? 2 : 1;

/// Boca de la chimenea, desde la esquina de abajo a la izquierda de la casa. De ella sale
/// el humo.
(double, double) chimneyOf((double, double, double, double, int) house) {
  final (_, _, w, h, kind) = house;
  return kind == 2 || kind == 7
      ? (w * .72, h + 5 * gableSteep(kind) + 1)
      : (w * .34 - 1.2, h + 5);
}

/// El árbol que se adorna: sitio y alto.
(double, double) feastTree(Landscape land) =>
    land.kind == LandKind.city ? (.648, 19) : (.624, 17);

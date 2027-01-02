import 'dart:math' as math;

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

/// Fila en la que se apoya una casa que empieza en [x] y mide [w], las dos en píxeles. Baja
/// [drop] desde el suelo de su centro y, si aun así una esquina quedase en el aire, hasta
/// pisar el punto más bajo de la ladera. La usan la casa, el humo y los adornos.
double houseBase(ToneBuffer b, Noise noise, double x, double w, double drop) {
  final base = ground(b, noise, x + w / 2) + drop * b.unit;
  // El muelle de la ciudad es llano: las de detrás van más arriba a propósito.
  if (b.land.kind == LandKind.city) return base;
  var low = base;
  for (var i = 0.0; i <= w; i++) {
    low = math.max(low, ground(b, noise, x + i) + b.unit);
  }
  return low;
}

/// Las casas de la cala: sitio, bajada, ancho, alto y forma, y si salen también en los formatos
/// pequeños. En cada bancal, una grande delante y otra más pequeña detrás, a su derecha.
const villageHouses = <House>[
  ((.572, -4, 12, 8, 0), false),
  ((.51, 3, 17, 9, 1), true),
  ((.692, -4, 13, 8, 1), false),
  ((.636, 3, 16, 9, 0), true),
  ((.812, 3, 14, 9, 0), true),
];

/// Si el lugar es una ciudadela: las casas del pueblo tras una gran muralla junto al agua.
bool isCitadel(Landscape land) =>
    land.size >= 2 &&
    !const {LandKind.city, LandKind.canals, LandKind.ice}.contains(land.kind);

/// Las del muelle de la ciudad: de vecinos, más altas y seguidas.
const _townHouses = <House>[
  ((.54, -2, 13, 24, 4), false),
  ((.512, 1, 12, 15, 3), true),
  ((.574, 1, 13, 18, 3), false),
  ((.692, -2, 14, 27, 4), false),
  ((.662, 1, 13, 16, 3), true),
  ((.727, 1, 13, 19, 3), false),
  ((.795, 1, 13, 21, 4), true),
];

/// Las de una ciudad con fondo propio: sitio, ancho y alto. En los formatos pequeños, una de
/// cada dos, con la forma sencilla [tiny].
List<House> _plots(int tiny, List<(double, double, double)> all) => [
  for (final (i, (at, w, h)) in all.indexed) ((at, 1, w, h, tiny), i.isEven),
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
  LandKind.cove => _someOf(land, (i) => _shapes[i]),
  LandKind.city => switch (land.town) {
    null => _townHouses,
    // Lo grande está en la otra orilla: aquí, casas de vecinos.
    Town.paris => _plots(1, [
      (.507, 15, 15),
      (.581, 13, 18),
      (.668, 16, 15),
      (.746, 14, 19),
      (.82, 16, 14),
    ]),
    Town.newYork => _plots(0, [
      (.507, 13, 17),
      (.572, 13, 13),
      (.668, 13, 18),
      (.733, 13, 14),
      (.8, 15, 18),
    ]),
    Town.london => _plots(0, [
      (.507, 12, 17),
      (.567, 12, 17),
      (.67, 12, 17),
      (.73, 12, 17),
    ]),
    Town.tokyo => _plots(1, [(.51, 15, 12), (.587, 11, 18), (.795, 13, 12)]),
    Town.venice => _plots(1, [
      (.507, 15, 15),
      (.58, 13, 12),
      (.668, 16, 14),
      (.747, 13, 12),
    ]),
    Town.amsterdam => _plots(1, [
      for (final (i, h) in const [
        18.0,
        22.0,
        16.0,
        21.0,
        17.0,
        23.0,
        18.0,
        15.0,
        20.0,
        17.0,
      ].indexed)
        (.5 + i * .051, 11, h),
    ]),
    Town.barcelona => _plots(0, [(.507, 14, 13), (.576, 13, 16)]),
    Town.berlin => _plots(0, [(.507, 14, 15), (.576, 13, 12)]),
    Town.madrid => _plots(1, [(.488, 13, 14)]),
    Town.moscow || Town.beijing => _plots(1, [(.507, 14, 8), (.578, 13, 8)]),
    Town.bangkok => _plots(1, [(.51, 14, 12), (.581, 12, 12)]),
    Town.dubai => _plots(5, [(.507, 14, 11), (.578, 13, 8)]),
    Town.sanFrancisco => _plots(2, [
      (.507, 11, 13),
      (.56, 11, 15),
      (.668, 11, 13),
      (.72, 11, 15),
    ]),
    Town.rio => _plots(0, [
      (.51, 14, 11),
      (.58, 13, 13),
      (.668, 14, 11),
      (.738, 12, 13),
    ]),
    Town.capeTown => _plots(1, [(.507, 17, 9), (.594, 9, 7), (.67, 18, 9)]),
    Town.cairo => _plots(5, [(.507, 14, 11), (.576, 13, 8), (.668, 13, 8)]),
    Town.jerusalem => _plots(5, [
      (.507, 14, 11),
      (.576, 13, 8),
      (.668, 15, 8),
      (.74, 12, 11),
    ]),
    Town.kyoto => _plots(1, [(.51, 16, 8), (.592, 10, 8), (.672, 17, 8)]),
    Town.seville ||
    Town.granada => _plots(1, [(.507, 14, 11), (.576, 13, 13), (.668, 14, 10)]),
    Town.florence => _plots(1, [
      (.507, 14, 12),
      (.576, 13, 14),
      (.668, 15, 12),
      (.744, 13, 14),
    ]),
    Town.budapest => _plots(1, const [(.506, 10, 13)]),
    Town.agra => _plots(5, const [(.506, 10, 8)]),
    Town.washington || Town.vienna => _plots(0, const [(.506, 10, 13)]),
    Town.krakow || Town.bergen => _plots(1, const [(.506, 10, 13)]),
    Town.kathmandu || Town.seoul => _plots(1, const [(.506, 11, 8)]),
    Town.samarkand => _plots(5, const [(.506, 10, 8)]),
    Town.quebec => _plots(1, [
      (.507, 13, 12),
      (.57, 13, 14),
      (.668, 13, 12),
      (.732, 13, 14),
    ]),
    Town.havana ||
    Town.buenosAires => _plots(0, [(.507, 14, 14), (.576, 13, 17)]),
    Town.cartagena || Town.cusco => _plots(1, [(.507, 14, 13), (.576, 13, 11)]),
    Town.zanzibar => _plots(5, [(.507, 14, 12), (.576, 13, 15)]),
    Town.hanoi => _plots(0, [
      (.503, 10, 20),
      (.552, 10, 25),
      (.601, 9, 18),
      (.668, 10, 23),
      (.717, 10, 19),
    ]),
    Town.marrakech => _plots(5, [(.507, 14, 11), (.576, 13, 8)]),
    Town.mexicoCity => _plots(0, [(.507, 14, 13), (.576, 12, 16)]),
    Town.sydney => _plots(0, [
      (.507, 12, 12),
      (.565, 12, 12),
      (.668, 12, 12),
      (.726, 12, 12),
    ]),
    Town.lucerne => _plots(1, [
      (.507, 14, 13),
      (.576, 13, 16),
      (.668, 14, 13),
      (.737, 12, 15),
    ]),
    Town.edinburgh => _plots(0, [
      (.507, 13, 16),
      (.57, 13, 19),
      (.668, 13, 16),
      (.732, 13, 18),
    ]),
    Town.copenhagen => _plots(1, [
      for (final (i, h) in const [
        20.0,
        24.0,
        19.0,
        23.0,
        21.0,
        25.0,
        20.0,
        23.0,
      ].indexed)
        (.5 + i * .062, 13, h),
    ]),
    Town.athens || Town.hongKong => _plots(0, [
      (.507, 14, 11),
      (.578, 12, 13),
      (.668, 13, 11),
      (.733, 13, 13),
    ]),
    Town.rome || Town.istanbul || Town.prague || Town.lisbon => _plots(1, [
      (.507, 14, 11),
      (.576, 13, 13),
      (.668, 14, 11),
      (.737, 12, 12),
    ]),
  },
  LandKind.mountain => _someOf(land, (i) => i == 2 ? 1 : 2),
  LandKind.country => _someOf(land, (_) => 1),
  LandKind.desert => _someOf(land, (_) => 5),
  LandKind.jungle => _someOf(land, (_) => 6),
  LandKind.north => _someOf(land, (_) => 7),
  LandKind.tropic => _someOf(land, (_) => 6),
  LandKind.savanna => _someOf(land, (_) => 8),
  LandKind.rice => _someOf(land, (i) => i.isEven ? 6 : 1),
  LandKind.vineyard => _someOf(land, (_) => 1),
  LandKind.forest => _someOf(land, (_) => 7),
  LandKind.atlantic => _someOf(land, (_) => 1),
  LandKind.steppe => _someOf(land, (_) => 9),
  LandKind.plateau => _someOf(land, (_) => 5),
  LandKind.canals => _canalHouses,
  // Allí vive poca gente.
  LandKind.ice => [
    for (final ((at, drop, w, h, _), always) in villageHouses)
      if (always) ((at, drop, w, h, 7), always),
  ],
};

const _shapes = [0, 1, 1, 0, 0];

/// En la aldea, dos casas sueltas; en el pueblo, todas, y en la ciudadela también.
List<House> _someOf(Landscape land, int Function(int) shape) => [
  for (final (i, ((at, drop, w, h, _), always)) in villageHouses.indexed)
    if (land.size > 0 || i == 1 || i == 4) ((at, drop, w, h, shape(i)), always),
];

/// Si la casa lleva chimenea.
bool hasChimney(int kind) => const {0, 2, 4, 7, 9}.contains(kind);

/// Filas que sube el tejado por cada escalón: en el norte, el doble.
int gableSteep(int kind) => kind == 7 ? 2 : 1;

/// Boca de la chimenea, desde la esquina de abajo a la izquierda de la casa. De ella sale
/// el humo.
(double, double) chimneyOf((double, double, double, double, int) house) {
  final (_, _, w, h, kind) = house;
  return kind == 2 || kind == 7
      ? (w * .38, h + 4 * gableSteep(kind) + 3)
      : (w * .34 - 1.2, h + 5);
}

/// El árbol que se adorna: sitio y alto.
(double, double) feastTree(Landscape land) => switch (land.town) {
  // Lo grande ocupa el sitio de siempre.
  Town.budapest ||
  Town.agra ||
  Town.washington ||
  Town.vienna ||
  Town.krakow ||
  Town.bergen ||
  Town.kathmandu ||
  Town.samarkand ||
  Town.seoul ||
  Town.copenhagen => (.484, 16),
  _ => land.kind == LandKind.city ? (.648, 19) : (.624, 17),
};

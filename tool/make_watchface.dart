// Dibuja las imágenes de la esfera para Wear OS y escribe su watchface.xml.
// Uso: dart run tool/make_watchface.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cala/data/indexed_png.dart';
import 'package:cala/domain/landscape.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/bitmaps.dart';
import 'package:cala/scene/noise.dart';
import 'package:cala/scene/painters/digit_painter.dart';
import 'package:cala/scene/painters/front_painter.dart';
import 'package:cala/scene/painters/land_painter.dart';
import 'package:cala/scene/scene_colors.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:cala/scene/tone_buffer.dart';

const res = 'watchface/src/main/res';

/// La esfera mide 450 y cada punto del dibujo ocupa 3: 150×150 puntos.
const cells = 150, dot = 3, side = cells * dot;

/// Filas del paisaje. Debajo va el panel, liso, con la hora y los datos.
const rows = 92;

/// Los paisajes que se eligen al mantener pulsada la esfera. Solo cuenta la memoria del
/// elegido: el límite de Google Play es para cada opción, no para todas juntas.
Landscape _landscape(LandKind kind) => switch (kind) {
  LandKind.cove => Landscape.cove,
  LandKind.city => Landscape(kind, coast: true, size: 2),
  LandKind.mountain => Landscape(kind, height: 2, style: LandStyle.north),
  LandKind.north ||
  LandKind.atlantic => Landscape(kind, coast: true, style: LandStyle.north),
  LandKind.forest || LandKind.canals => Landscape(kind, style: LandStyle.north),
  LandKind.rice => Landscape(kind, style: LandStyle.asia),
  _ => Landscape(kind, coast: true),
};

/// Momentos del día, con el amanecer a las 7 y el anochecer a las 19.
const phases = {
  'dawn': 6.5,
  'morning': 9.0,
  'noon': 12.5,
  'afternoon': 15.5,
  'golden': 17.6,
  'sunset': 18.7,
  'night': 22.5,
};

const _clouds = {
  SkyKind.clear: 5.0,
  SkyKind.partly: 45.0,
  SkyKind.cloudy: 100.0,
  SkyKind.fog: 80.0,
  SkyKind.rain: 90.0,
  SkyKind.snow: 90.0,
  SkyKind.storm: 95.0,
};

/// Con estos cielos se ve la luna: una imagen por cada una de sus ocho fases.
const _moonSkies = [SkyKind.clear, SkyKind.partly];

const _ink = 0xFFFFF3CF;

/// Lo que se mueve al mirar el reloj, y solo unos segundos para gastar poca batería. Google
/// Play no admite más de 100 MB de imágenes, así que no cabe el paisaje entero: va un
/// recorte, en puntos, con el agua, el velero y el gato, y una capa de lluvia o de nieve
/// común a todas las horas.
const _part = (x: 4, y: 50, w: 142, h: 38);

/// Imágenes de cada recorte, que van y vuelven, y segundos entre una y otra.
const _frames = 4, _gap = .34;

/// Imágenes de la lluvia y de la nieve, que empalman con la primera.
const _drops = 6;

/// Imágenes por segundo, y cuántas en total.
const _rate = 6, _total = 48;

/// Alto de los números de la hora y de los grados, en puntos.
const _big = 28, _small = 15;

void main() {
  final folder = Directory('$res/drawable-nodpi')..createSync(recursive: true);
  for (final f in folder.listSync()) {
    if (f.uri.pathSegments.last.startsWith(
      RegExp('scene_|digit_|sky_|ambient|fall_|land_'),
    )) {
      f.deleteSync();
    }
  }
  final engine = SceneEngine(cells, rows, round: true);
  for (final kind in LandKind.values) {
    for (final sky in SkyKind.values) {
      for (final MapEntry(key: phase, value: hour) in phases.entries) {
        final moons = phase == 'night' && _moonSkies.contains(sky);
        for (var moon = 0; moon < (moons ? 8 : 1); moon++) {
          final state = SceneState()
            ..advance(
              SceneParams(
                hour: hour,
                sky: sky,
                cloud: _clouds[sky]!,
                // En calma: un recorte no puede partir los juncos.
                windKmh: 5,
                sunrise: 7,
                sunset: 19,
                moonPhase: moon / 8,
                land: _landscape(kind),
              ),
              snap: true,
            );
          final name =
              'scene_${kind.name}_${sky.name}_$phase${moons ? '_$moon' : ''}';
          final colors = SceneColors(engine.render(state, 4, falling: false));
          _panels[name] = _hex(engine.pixels.last);
          _saveScene(name, engine.pixels, colors);
          if (phase == 'morning' && sky == SkyKind.partly) {
            _saveThumb(kind, engine.pixels, colors);
          }
          for (var i = 0; i < _frames; i++) {
            engine.render(state, 4 + i * _gap, falling: false);
            const r = _part;
            final cut = Uint32List(r.w * r.h);
            for (var p = 0; p < cut.length; p++) {
              cut[p] = engine.pixels[(r.y + p ~/ r.w) * cells + r.x + p % r.w];
            }
            File('$res/drawable-nodpi/${name}_sea$i.png').writeAsBytesSync(
              encodeIndexedPng(
                _enlarge(cut, r.w, r.h),
                r.w * dot,
                r.h * dot,
                colors,
              ),
            );
          }
        }
      }
    }
    _saveAmbient(engine, kind);
  }
  _saveFalling();
  _saveDigits('big', '0123456789:', _big);
  _saveDigits('small', '0123456789-°CF', _small);
  for (final MapEntry(:key, :value) in skyBitmaps.entries) {
    _saveIcon('sky_${key.name}', value);
  }
  _saveIcon('sky_moon', moonBitmap);
  File('assets/fonts/CalaPixel-Regular.ttf').copySync(
    (File('$res/font/cala_pixel.ttf')..createSync(recursive: true)).path,
  );
  File('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png').copySync(
    (File(
      '$res/mipmap-xxxhdpi/ic_launcher.png',
    )..createSync(recursive: true)).path,
  );
  File('$res/raw/watchface.xml')
    ..createSync(recursive: true)
    ..writeAsStringSync(_xml());
}

/// Cada punto, ampliado a 3×3: así el reloj no lo difumina al agrandarlo.
Uint32List _enlarge(Uint32List pixels, int width, int height) {
  final out = Uint32List(width * height * dot * dot);
  for (var y = 0; y < height * dot; y++) {
    for (var x = 0; x < width * dot; x++) {
      out[y * width * dot + x] = pixels[y ~/ dot * width + x ~/ dot];
    }
  }
  return out;
}

void _saveScene(String name, Uint32List pixels, SceneColors colors) =>
    File('$res/drawable-nodpi/$name.png').writeAsBytesSync(
      encodeIndexedPng(_enlarge(pixels, cells, rows), side, rows * dot, colors),
    );

/// Color del panel de cada escena: el del suelo, que sigue hasta abajo.
final _panels = <String, String>{};

String _hex(int rgba) =>
    '#ff${[rgba, rgba >> 8, rgba >> 16].map((v) => (v & 255).toRadixString(16).padLeft(2, '0')).join()}';

/// La muestra de cada paisaje en los ajustes de la esfera: la parte de las casas.
void _saveThumb(LandKind kind, Uint32List pixels, SceneColors colors) {
  const size = 48, x = 74, y = 22;
  File('$res/drawable-nodpi/land_${kind.name}.png').writeAsBytesSync(
    encodeIndexedPng(
      _enlarge(
        Uint32List.fromList([
          for (var p = 0; p < size * size; p++)
            pixels[(y + p ~/ size) * cells + x + p % size],
        ]),
        size,
        size,
      ),
      size * dot,
      size * dot,
      colors,
    ),
  );
}

/// Con la pantalla en reposo: fondo negro, el perfil del paisaje en una línea tenue y
/// sus luces. Google pide que no se encienda más del 15 % de la pantalla.
void _saveAmbient(SceneEngine engine, LandKind kind) {
  final place = _landscape(kind);
  Uint32List scene(double hour, SkyKind sky, double cloud) {
    final state = SceneState()
      ..advance(
        SceneParams(
          hour: hour,
          sky: sky,
          cloud: cloud,
          windKmh: 10,
          sunrise: 7,
          sunset: 19,
          moonPhase: 0,
          land: place,
        ),
        snap: true,
      );
    final colors = SceneColors(engine.render(state, 4));
    // El número de tono de cada píxel, de 0 a 4.
    final tones = [for (final argb in colors.argb.take(5)) _rgba(argb)];
    return Uint32List.fromList([
      for (final p in engine.pixels) math.max(0, tones.indexOf(p)),
    ]);
  }

  const line = 0xFF46549C, glow = 0xFF2A3468, wall = 0xFF8E8FB4;
  const lamp = 0xFFFFE9B0;
  final out = Uint32List(cells * rows)..fillRange(0, cells * rows, _black);
  void put(int x, int y, int argb) {
    if (x < 0 || y < 0 || x >= cells || y >= rows) return;
    out[y * cells + x] = _rgba(argb);
  }

  // El perfil: donde empieza la tierra, y el contorno del primer plano y del gato.
  final b = ToneBuffer(cells, rows, round: true, land: place);
  final noise = Noise(SceneRandom());
  final land = b.tones..fillRange(0, b.tones.length, -1);
  final map = landRelief(b, noise);
  final calm = SceneState()
    ..advance(
      SceneParams(
        hour: 22.5,
        sky: SkyKind.clear,
        cloud: 0,
        windKmh: 5,
        sunrise: 7,
        sunset: 19,
        land: place,
      ),
      snap: true,
    );
  paintLand(b, map, landLook(b, calm, null), noise);
  final near = ToneBuffer(cells, rows, round: true, land: place);
  near.tones.fillRange(0, near.tones.length, 1);
  paintForeground(near, calm, noise, 0);
  bool front(int x, int y) =>
      x < 0 || x >= cells || y >= rows || near.tones[y * cells + x] < .05;
  for (var x = 0; x < cells; x++) {
    for (var y = 1; y < rows; y++) {
      final p = y * cells + x, above = p - cells;
      if (y < b.horizon && land[p] >= 0 && land[above] < 0) put(x, y, line);
      final edge = !front(x, y - 1) || !front(x - 1, y) || !front(x + 1, y);
      if (front(x, y) && edge) put(x, y, line);
      if (y == b.horizon && x % 3 == 0) put(x, y, glow);
    }
  }
  // El haz del faro, en trama.
  final lx = lighthouseX(b).round(), ly = lampY(b, noise).round();
  for (var i = 5; kind == LandKind.cove && i < 34; i++) {
    for (var j = -(i ~/ 9); j <= i ~/ 9; j++) {
      if ((i + j) % 3 == 0) put(lx - i, ly + j, glow);
    }
  }
  // Las luces: estrellas, ventanas, linterna, velas y ojos del gato.
  final night = scene(22.5, SkyKind.clear, 0);
  for (var p = 0; p < night.length; p++) {
    final x = p % cells, y = p ~/ cells;
    // Las estrellas, solo las mayores y tenues: no compiten con la hora.
    final star = land[p] < 0 && y < b.horizon - 14 * b.unit;
    if (star && night[p] == 4) put(x, y, line);
    if (!star && night[p] >= 3) put(x, y, night[p] == 4 ? lamp : wall);
  }
  // Cada punto, de 2×2 en su celda de 3×3: enciende menos de la mitad y deja
  // sitio para las cifras más anchas.
  final fine = _enlarge(out, cells, rows);
  for (var p = 0; p < fine.length; p++) {
    if (p % side % dot == dot - 1 || p ~/ side % dot == dot - 1) {
      fine[p] = _rgba(_black);
    }
  }
  _savePng(
    'ambient_${kind.name}',
    fine,
    side,
    rows * dot,
  );
}

const _black = 0xFF000000;

List<String> _glyph(String c, int size) {
  if (c == 'C' || c == 'F') {
    // La unidad va con su grado, encima de ella: es un solo signo.
    return temperatureBitmap('°', size, c);
  }
  if (c != ':') return digitBitmap(c, size);
  final at = {
    for (final y in const [.3, .68]) (size * y).round(),
  };
  return [
    for (var y = 0; y < size; y++)
      at.any((a) => y >= a - 1 && y <= a + 2) ? '####' : '....',
  ];
}

String _glyphName(String set, String c) =>
    'digit_${set}_${switch (c) {
      ':' => 'colon',
      '-' => 'minus',
      '°' => 'degree',
      _ => c.toLowerCase(),
    }}';

/// Los números de Cala. Van sobre el panel liso: sin contorno.
void _saveDigits(String set, String signs, int size) {
  for (final c in signs.split('')) {
    _saveSign(_glyphName(set, c), _glyph(c, size));
  }
}

/// Los iconos de 9×9 de la aplicación, al doble para que hagan juego con los grados.
void _saveIcon(String name, List<String> rows) => _saveSign(name, [
  for (final row in rows)
    for (var i = 0; i < 2; i++) row.split('').map((c) => c * 2).join(),
]);

/// Con un punto libre alrededor, que separa unos signos de otros.
void _saveSign(String name, List<String> rows) {
  final w = rows[0].length + 2, h = rows.length + 2;
  final out = Uint32List(w * h);
  for (var y = 0; y < h - 2; y++) {
    for (var x = 0; x < w - 2; x++) {
      if (rows[y][x] == '#') out[(y + 1) * w + x + 1] = _rgba(_ink);
    }
  }
  _savePng(name, _enlarge(out, w, h), w * dot, h * dot);
}

void _savePng(String name, Uint32List pixels, int width, int height) {
  final raw = BytesBuilder();
  for (var y = 0; y < height; y++) {
    raw
      ..addByte(0)
      ..add(Uint8List.sublistView(pixels, y * width, (y + 1) * width));
  }
  final header = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8)
    ..setUint8(9, 6);
  File('$res/drawable-nodpi/$name.png').writeAsBytesSync([
    137, 80, 78, 71, 13, 10, 26, 10, //
    ...pngChunk('IHDR', header.buffer.asUint8List()),
    ...pngChunk('IDAT', zlib.encode(raw.takeBytes())),
    ...pngChunk('IEND', const []),
  ]);
}

// ---------------------------------------------------------------- watchface.xml

/// Si es de día dentro de [ahead] horas. Lo dice el tiempo del reloj, que
/// conoce el amanecer del lugar; sin él, de 7 a 19.
String _day(int ahead) {
  const now = '[WEATHER.IS_AVAILABLE]', light = '[WEATHER.IS_DAY]';
  final clock =
      '(!$now && [HOUR_0_23] >= ${7 - ahead} && [HOUR_0_23] < ${19 - ahead})';
  // Sin saber la hora siguiente se supone igual que ahora: el reloj daría un
  // alba o un ocaso falsos.
  final today = '(($now && $light) || $clock)';
  if (ahead == 0) return today;
  final at = 'WEATHER.HOURS.$ahead', known = '[$at.IS_AVAILABLE]';
  return '(($known && [$at.IS_DAY]) || (!$known && $today))';
}

final _phaseTests = {
  'dawn': '!${_day(0)} && ${_day(1)}',
  'night': '!${_day(0)} && !${_day(1)}',
  'sunset': '${_day(0)} && !${_day(1)}',
  'golden': '${_day(0)} && ${_day(1)} && !${_day(2)}',
  'morning': '${_day(0)} && ${_day(1)} && ${_day(2)} && [HOUR_0_23] < 11',
  'afternoon': '${_day(0)} && ${_day(1)} && ${_day(2)} && [HOUR_0_23] >= 14',
};

/// Estados de `WEATHER.CONDITION`. Los que faltan son el despejado; el 0 es que
/// el reloj no lo sabe.
const _skyCodes = {
  SkyKind.partly: [0, 14, 15],
  SkyKind.cloudy: [2],
  SkyKind.fog: [3, 13],
  SkyKind.rain: [4, 6, 12],
  SkyKind.snow: [5, 7, 10, 11],
  SkyKind.storm: [9],
};

const _panelTop = (rows - 1) * dot;

String _image(String name) => [
  '<PartImage x="0" y="0" width="$side" height="${rows * dot}">'
      '<Image resource="$name"/></PartImage>',
  _animation(_part.x * dot, _part.y * dot, _part.w * dot, _part.h * dot, [
    // Va y vuelve.
    for (var i = 0; i < _frames; i++) '${name}_sea$i',
    for (var i = _frames - 2; i > 0; i--) '${name}_sea$i',
  ]),
  // Empieza una fila antes: si no, al ampliarla se ve una raya entre los dos.
  '<PartDraw x="0" y="$_panelTop" width="$side" height="${side - _panelTop}">'
      '<Rectangle x="0" y="0" width="$side" height="${side - _panelTop}">'
      '<Fill color="${_panels[name]}"/></Rectangle></PartDraw>',
].join('\n');

/// Se mueve unos segundos cuando se enciende la pantalla y vuelve a la primera imagen.
String _animation(int x, int y, int w, int h, List<String> images) {
  final loops = _total ~/ images.length;
  return [
    '<PartAnimatedImage x="$x" y="$y" width="$w" height="$h">',
    '<AnimationController play="ON_VISIBLE" '
        'beforePlaying="FIRST_FRAME" afterPlaying="FIRST_FRAME"/>',
    '<SequenceImages loopCount="$loops" thumbnail="${images[0]}" '
        'frameRate="$_rate">',
    for (final image in images) '<Image resource="$image"/>',
    '</SequenceImages>',
    '</PartAnimatedImage>',
  ].join('\n');
}

String _falling(SkyKind sky) => _animation(0, 0, side, rows * dot, [
  for (var i = 0; i < _drops; i++)
    'fall_${sky == SkyKind.snow ? 'snow' : 'rain'}$i',
]);

/// Gotas y copos sobre fondo transparente. Tras la última imagen cada uno está donde
/// empezaba otro: el bucle no da un salto.
void _saveFalling() {
  for (final snow in const [false, true]) {
    for (var i = 0; i < _drops; i++) {
      final r = SceneRandom(snow ? 91 : 57), out = Uint32List(cells * rows);
      void put(double x, double y, int color) {
        final px = x.floor() % cells, py = y.floor();
        if (py >= 0 && py < rows) out[py * cells + px] = color;
      }

      for (var q = 0; q < (snow ? 16 : 34); q++) {
        final x = r.next() * cells, y = r.next(), near = r.next();
        final color = _rgba(near > .45 ? 0xFFFFF3CF : 0xFFB9BDC4);
        // Una gota cruza la pantalla en cada vuelta; un copo, la sexta parte.
        for (var copy = 0; copy < (snow ? 6 : 1); copy++) {
          final way = (y + (i / _drops + copy) / (snow ? 6 : 1)) % 1;
          if (snow) {
            final sway = math.sin((way + near) * math.pi * 2) * 4;
            final big = near > .72;
            for (final (dx, dy) in [
              (0, 0),
              if (big) ...[(1, 0), (0, 1), (1, 1)],
            ]) {
              put(x + sway + dx, way * rows + dy, color);
            }
          } else {
            final long = 4 + near * 6;
            for (var j = 0.0; j < long; j++) {
              final py = way * (rows + 12) - 12 + j;
              put(x - py * .25, py, color);
            }
          }
        }
      }
      _savePng(
        'fall_${snow ? 'snow' : 'rain'}$i',
        _enlarge(out, cells, rows),
        side,
        rows * dot,
      );
    }
  }
}

/// El primer caso que se cumpla o, si no hay ninguno, [otherwise].
String _choose(
  Map<String, String> tests,
  String Function(String) body,
  String otherwise,
) => [
  '<Condition><Expressions>',
  for (final MapEntry(:key, :value) in tests.entries)
    '<Expression name="$key"><![CDATA[$value]]></Expression>',
  '</Expressions>',
  for (final key in tests.keys)
    '<Compare expression="$key">${body(key)}</Compare>',
  if (otherwise.isNotEmpty) '<Default>$otherwise</Default>',
  '</Condition>',
].join('\n');

String _scene(LandKind land, SkyKind sky, String phase) {
  final name = 'scene_${land.name}_${sky.name}_$phase';
  if (phase != 'night' || !_moonSkies.contains(sky)) return _image(name);
  return _choose(
    {for (var i = 1; i < 8; i++) 'moon$i': '[MOON_PHASE_TYPE] == $i'},
    (key) => _image('${name}_${key.substring(4)}'),
    _image('${name}_0'),
  );
}

String _skyScenes(LandKind land, SkyKind sky) => _choose(
  _phaseTests,
  (phase) => _scene(land, sky, phase),
  _scene(land, sky, 'noon'),
);

/// Lo del paisaje elegido.
String _byLand(String Function(LandKind) body) => [
  '<ListConfiguration id="land">',
  for (final land in LandKind.values)
    '<ListOption id="${land.name}">${body(land)}</ListOption>',
  '</ListConfiguration>',
].join('\n');

String _bitmapFont(String set, String signs, int size) => [
  '<BitmapFont name="$set">',
  for (final c in signs.split(''))
    '<Character name="$c" resource="${_glyphName(set, c)}" '
        'width="${(_glyph(c, size)[0].length + 2) * dot}" '
        'height="${(size + 2) * dot}"/>',
  '</BitmapFont>',
].join('\n');

String _isSky(List<int> codes) =>
    '[WEATHER.IS_AVAILABLE] && '
    '(${codes.map((v) => '[WEATHER.CONDITION] == $v').join(' || ')})';

final _wetTests = {
  for (final MapEntry(:key, :value) in _skyCodes.entries)
    if (key.isWet) key.name: _isSky(value),
};

/// Lo de [body] para el cielo que da el reloj; si no lo da, el despejado.
String _bySky(String Function(SkyKind) body) => _choose(
  {
    for (final MapEntry(:key, :value) in _skyCodes.entries)
      key.name: _isSky(value),
  },
  (name) => body(SkyKind.values.byName(name)),
  body(SkyKind.clear),
);

/// Filas del panel, en puntos: la hora y, debajo, los datos.
const _timeTop = 86, _dataTop = 117;

String _degrees(String content) =>
    '<PartText x="${_col(47)}" y="${_dataTop * dot}" width="${_col(38)}" height="${(_small + 2) * dot}">'
    '<Text align="CENTER"><BitmapFont family="small" size="${(_small + 2) * dot}">'
    '$content</BitmapFont></Text></PartText>';

int _col(int cells) => cells * dot;

/// Un dato en °C (1) o en °F (2), venga como venga del reloj.
String _parameter(String source, int unit) {
  final value = '[WEATHER.$source]', now = '[WEATHER.TEMPERATURE_UNIT]';
  return '<Parameter expression="${unit == 1 ? '$now == 2 ? round(($value - 32) * 5 / 9) : $value' : '$now == 1 ? round($value * 9 / 5 + 32) : $value'}"/>';
}

/// La unidad se elige al mantener pulsada la esfera; si no, es la del reloj. Los nombres están en
/// `strings.xml`.
String _byUnit(String Function(int unit, String letter) body) => _choose(
  {
    'fahrenheit':
        '[CONFIGURATION.units] == "fahrenheit" || '
        '([CONFIGURATION.units] == "auto" && [WEATHER.TEMPERATURE_UNIT] == 2)',
  },
  (_) => body(2, 'F'),
  body(1, 'C'),
);

String _icon(String name) =>
    '<PartImage x="${_col(26)}" y="${(_dataTop - 1) * dot}" width="60" height="60">'
    '<Image resource="sky_$name"/></PartImage>';

/// Icono, grados y, debajo de la fecha, mínima y máxima, en la unidad del reloj. Si la última actualización ha fallado se siguen viendo, más apagados.
String _weather() => [
  '<Group name="weather" x="0" y="0" width="$side" height="$side">',
  '<Transform target="alpha" value="[WEATHER.IS_ERROR] ? 160 : 255"/>',
  _bySky(
    (sky) => sky == SkyKind.clear
        ? _choose({'day': _day(0)}, (_) => _icon('clear'), _icon('moon'))
        : _icon(sky.name),
  ),
  _byUnit(
    (unit, letter) => _degrees(
      '<Template>%d$letter${_parameter('TEMPERATURE', unit)}</Template>',
    ),
  ),
  _choose(
    {'range': '[CONFIGURATION.range] == "TRUE"'},
    (_) => _byUnit(
      // Sin letra: la lleva el número de al lado.
      (unit, _) => _line(
        _dataTop + 9,
        '%d°/%d°${_parameter('DAY_TEMPERATURE_LOW', unit)}'
        '${_parameter('DAY_TEMPERATURE_HIGH', unit)}',
      ),
    ),
    '',
  ),
  '</Group>',
].join('\n');

/// Un texto pequeño a la derecha de los grados.
String _line(int row, String template) =>
    '<PartText x="${_col(88)}" y="${row * dot}" width="${_col(44)}" height="30">'
    '<Text align="START"><Font family="cala_pixel" size="27" '
    'color="#${_ink.toRadixString(16)}">'
    '<Template>$template</Template></Font></Text></PartText>';

const _date =
    '%s %s<Parameter expression="[DAY_OF_WEEK_S]"/><Parameter expression="[DAY]"/>';

String _xml() {
  const big = (_big + 2) * dot;
  return '''
<?xml version="1.0" encoding="utf-8"?>
<!-- Lo escribe tool/make_watchface.dart: no cambiar a mano. -->
<WatchFace width="$side" height="$side" clipShape="CIRCLE">
<Metadata key="CLOCK_TYPE" value="DIGITAL"/>
<Metadata key="PREVIEW_TIME" value="10:08:00"/>
<BitmapFonts>
${_bitmapFont('big', '0123456789:', _big)}
${_bitmapFont('small', '0123456789-°CF', _small)}
</BitmapFonts>
<UserConfigurations>
<ListConfiguration id="land" displayName="land" defaultValue="cove">
${[for (final land in LandKind.values) '<ListOption id="${land.name}" displayName="land_${land.name}" icon="land_${land.name}"/>'].join('\n')}
</ListConfiguration>
<ListConfiguration id="units" displayName="units" defaultValue="auto">
<ListOption id="auto" displayName="units_auto"/>
<ListOption id="celsius" displayName="units_celsius"/>
<ListOption id="fahrenheit" displayName="units_fahrenheit"/>
</ListConfiguration>
<BooleanConfiguration id="range" displayName="range" defaultValue="TRUE"/>
</UserConfigurations>
<Scene backgroundColor="#ff000000">
<Group name="scene" x="0" y="0" width="$side" height="$side">
<Variant mode="AMBIENT" target="alpha" value="0"/>
${_byLand((land) => _bySky((sky) => _skyScenes(land, sky)))}
${_choose(_wetTests, (name) => _falling(SkyKind.values.byName(name)), '')}
</Group>
<Group name="rest" x="0" y="0" width="$side" height="$side" alpha="0">
<Variant mode="AMBIENT" target="alpha" value="215"/>
${_byLand((land) => '<PartImage x="0" y="0" width="$side" height="${rows * dot}"><Image resource="ambient_${land.name}"/></PartImage>')}
</Group>
${_choose({'weather': '[WEATHER.IS_AVAILABLE]'}, (_) => _weather(), _degrees('--°'))}
${_choose({'both': '[WEATHER.IS_AVAILABLE] && [CONFIGURATION.range] == "TRUE"'}, (_) => _line(_dataTop - 1, _date), _line(_dataTop + 4, _date))}
<DigitalClock x="0" y="0" width="$side" height="$side">
<TimeText format="hh:mm" hourFormat="SYNC_TO_DEVICE" align="CENTER" x="0" y="${_timeTop * dot}" width="$side" height="$big">
<BitmapFont family="big" size="$big"/>
</TimeText>
</DigitalClock>
</Scene>
</WatchFace>
''';
}

/// De 0xAARRGGBB al orden de bytes de la escena.
int _rgba(int argb) =>
    0xFF000000 |
    (argb & 255) << 16 |
    (argb >> 8 & 255) << 8 |
    (argb >> 16 & 255);

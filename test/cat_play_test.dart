import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/cat_play.dart';
import 'package:cala/scene/pet_strip.dart';
import 'package:cala/scene/pixel_scene.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// El gato, donde sale en un móvil.
CatPlay _cat() => CatPlay()
  ..left = 138
  ..top = 230;

void _wait(CatPlay p, double seconds) {
  for (var t = 0.0; t < seconds; t += .062) {
    p.tick(.062);
  }
}

void main() {
  test('caricia, seguir la luz y zarpazo', () {
    final p = _cat()..tap(145, 238);
    expect((p.petted, p.visible), (true, false));
    _wait(p, 2);
    expect(p.petted, isFalse);
    p.tap(60, 200);
    expect((p.petted, p.look), (false, -1));
    final height = p.y;
    _wait(p, 5.5);
    expect(p.y, lessThan(height - 100), reason: 'se va volando');
    _wait(p, .3);
    expect(p.look, isNull);
    p
      ..start(110, 225)
      ..move(130, 225);
    var reach = 0.0;
    for (var i = 0; i < 30; i++) {
      p.tick(.062);
      if (p.reach > reach) reach = p.reach;
    }
    expect(reach, greaterThan(.9));
    expect(p.x, lessThan(125), reason: 'la lucecita se escapa');
  });

  test('se duerme sin compañía, no con lluvia, y despierta al tocar', () {
    final p = _cat();
    _wait(p, 30);
    expect(p.asleep(night: true, wet: false), isTrue);
    expect(p.asleep(night: false, wet: false), isFalse);
    expect(p.asleep(night: true, wet: true), isFalse);
    p.tap(60, 200);
    expect(p.asleep(night: true, wet: false), isFalse);
  });

  test('se tumba y se levanta poco a poco', () {
    final p = _cat();
    expect(p.lie(down: true), 1, reason: 'la primera vez, ya tumbado');
    p.lie(down: false);
    var last = 1.0;
    for (var i = 0; i < 8; i++) {
      p.tick(.062);
      final now = p.lie(down: false);
      expect(last - now, inInclusiveRange(0, .2));
      last = now;
    }
    expect(last, 0);
  });

  test('la mariposa posada huye si Cala se mueve', () {
    final p = _cat();
    expect(p.flee(39, 9), isFalse);
    p.tap(145, 238);
    expect(p.flee(39.1, 9.1), isTrue);
    _wait(p, 2);
    // Sigue huyendo aunque Cala ya esté quieta, y en la ronda siguiente vuelve.
    expect(p.flee(41.1, 11.1), isTrue);
    expect(p.flee(64, 4), isFalse);
  });

  test('de día viene una mariposa y de noche una luciérnaga', () {
    SceneState at(double hour) => SceneState()
      ..advance(
        SceneParams(
          hour: hour,
          sky: SkyKind.clear,
          cloud: 0,
          windKmh: 5,
          feelsLike: 22,
          sunrise: 7,
          sunset: 20,
        ),
        snap: true,
      );
    // En la pantalla y donde Cala mide menos.
    for (final (w, h) in const [(216, 278), (108, 185)]) {
      final engine = SceneEngine(w, h), day = at(13);
      for (final seconds in [9.5, 10.0]) {
        engine.render(day, seconds);
        final alone = Uint32List.fromList(engine.pixels);
        final play = CatPlay();
        engine.render(day, seconds, play: play);
        // En las celdas de la escena, sin puntos finos.
        expect(engine.details, isEmpty);
        // Lo que hay sobre las orejas.
        final xs = <int>[], ys = <int>[];
        for (var y = 0; y < play.top.floor(); y++) {
          for (var x = 0; x < w; x++) {
            if (engine.pixels[y * w + x] == alone[y * w + x]) continue;
            xs.add(x);
            ys.add(y);
          }
        }
        // Más estrecha que la cabeza, y apoyada en la oreja: sin hueco debajo.
        expect(xs.reduce(math.max) - xs.reduce(math.min), lessThan(9));
        expect(ys.reduce(math.max), play.top.floor() - 1);
      }
    }
    // La bola, solo luz, y fina.
    final engine = SceneEngine(216, 278)..render(at(23), 10, play: CatPlay());
    final x = engine.details.map((d) => d.dx);
    expect(x.reduce(math.max) - x.reduce(math.min), lessThan(14));
    expect({for (final d in engine.details) d.ink}, {2, 3, 4});
    // Sin gato que juegue no viene nadie.
    engine.render(SceneState(), 10);
    expect(engine.details, isEmpty);
  });

  test('dormido se apoya en la roca, sin hueco debajo', () {
    final engine = SceneEngine(216, 278);
    final s = SceneState()
      ..advance(
        const SceneParams(
          hour: 13,
          sky: SkyKind.clear,
          cloud: 5,
          windKmh: 5,
          sunrise: 7.6,
          sunset: 18.4,
        ),
        snap: true,
      );
    final play = CatPlay();
    _wait(play, 120);
    for (final t in [1.0, 2.5]) {
      engine.render(s, t, play: play);
      final ground = engine.pixels.last;
      for (var c = 3; c < 18; c++) {
        final x = (play.left + c * play.scale).round();
        // Desde la panza hasta abajo, todo del color de la roca.
        for (var y = (play.top + 21 * play.scale).round(); y < 278; y++) {
          expect(engine.pixels[y * 216 + x], ground, reason: '$x, $y');
        }
      }
    }
  });

  test('el paraguas se abre siempre del derecho y el viento lo vuelve después', () {
    const step = .062;
    bool turned(double turn) => turn > 9 && turn < 12.4;
    // Empieza a llover con rachas en cualquier momento, poco a poco o de golpe.
    for (final opening in const [0.0, 1.5]) {
      for (var start = 1.0; start < 20; start += .5) {
        final play = CatPlay();
        double? first;
        for (var t = 0.0; t < start + 40; t += step) {
          final open = t < start
              ? 0.0
              : opening == 0
              ? 1.0
              : ((t - start) / opening).clamp(0.0, 1.0);
          final turn = play.umbrellaTurn(t, open: open, gusty: true);
          if (turned(turn)) first ??= t;
        }
        expect(first, isNotNull, reason: 'empieza en $start');
        expect(first! - start - opening, greaterThan(8), reason: '$start');
      }
    }
    // Una vuelta empezada no se corta porque amaine.
    final play = CatPlay();
    var last = 0.0;
    for (var t = 0.0; t < 30; t += step) {
      last = play.umbrellaTurn(t, open: 1, gusty: t < 26);
      if (t > 25.2 && t < 29.8) expect(last, closeTo(t - 16, .001));
    }
  });

  test('se sacude si se le vuelve el paraguas o al tocarlo, y seco no', () {
    final engine = SceneEngine(216, 278);
    Uint32List at(
      SkyKind sky,
      double seconds, {
      double gust = 10,
      bool pet = false,
    }) {
      final s = SceneState()
        ..advance(
          SceneParams(
            hour: 13,
            sky: sky,
            cloud: 90,
            windKmh: 5,
            gustKmh: gust,
            sunrise: 7.6,
            sunset: 18.4,
          ),
          snap: true,
        );
      final play = CatPlay();
      engine.render(s, seconds, play: play);
      if (pet) {
        play.tap(play.left + 8, play.top + 10);
        play.tick(.5);
        engine.render(s, seconds, play: play);
      }
      return Uint32List.fromList(engine.pixels);
    }

    // Lo que cambia alrededor del gato respecto a la escena sin jugar.
    int drops(SkyKind sky, double seconds, {double gust = 10}) {
      final s = SceneState()
        ..advance(
          SceneParams(
            hour: 13,
            sky: sky,
            cloud: 90,
            windKmh: 5,
            gustKmh: gust,
            sunrise: 7.6,
            sunset: 18.4,
          ),
          snap: true,
        );
      final withCat = at(sky, seconds, gust: gust);
      engine.render(s, seconds, play: CatPlay()..still = true);
      var n = 0;
      for (var i = 0; i < withCat.length; i++) {
        if (withCat[i] != engine.pixels[i]) n++;
      }
      return n;
    }

    expect(drops(SkyKind.rain, 12.9, gust: 60), greaterThan(40));
    expect(drops(SkyKind.rain, 4, gust: 60), 0);
    expect(drops(SkyKind.rain, 12.9), 0, reason: 'bajo el paraguas');
    expect(drops(SkyKind.cloudy, 9.5), 0);
    // Al tocarlo, también fuera de su turno.
    final calm = at(SkyKind.rain, 13), pet = at(SkyKind.rain, 13, pet: true);
    var n = 0;
    for (var i = 0; i < calm.length; i++) {
      if (calm[i] != pet[i]) n++;
    }
    expect(n, greaterThan(60));
  });

  testWidgets('el dedo en vertical sigue moviendo la pantalla', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ListView(
          controller: scroll,
          children: const [
            SizedBox(
              height: 460,
              child: PixelScene(
                playful: true,
                params: SceneParams(
                  hour: 13,
                  sky: SkyKind.clear,
                  cloud: 5,
                  windKmh: 10,
                  sunrise: 7.6,
                  sunset: 18.4,
                ),
              ),
            ),
            SizedBox(height: 900),
          ],
        ),
      ),
    );
    final at = tester.getCenter(find.byType(PixelScene));
    await tester.dragFrom(at, const Offset(90, 0));
    expect(scroll.offset, 0);
    await tester.dragFrom(at, const Offset(0, -150));
    await tester.pump();
    expect(scroll.offset, greaterThan(80));
  });

  group('Cala según el tiempo', () {
    final engine = SceneEngine(216, 278);
    SceneState state(
      SkyKind sky, {
      double felt = 12,
      double gust = 10,
      double hour = 13,
    }) => SceneState()
      ..advance(
        SceneParams(
          hour: hour,
          sky: sky,
          cloud: 0,
          windKmh: 10,
          gustKmh: gust,
          rainMm: 1,
          feelsLike: felt,
          celsius: felt,
          sunrise: 7.6,
          sunset: 18.4,
          moonPhase: .5,
        ),
        snap: true,
      );
    Uint32List draw(SceneState s, double at, CatPlay play) {
      engine.render(s, at, play: play);
      final out = Uint32List.fromList(engine.pixels);
      // Lo fino, en la celda en la que cae.
      for (final d in engine.details) {
        final x = (d.x + d.dx / 2).floor(), y = (d.y + d.dy / 2).floor();
        out[y * 216 + x] = d.ink;
      }
      return out;
    }

    // Lo que cambia entre dos dibujos, solo alrededor del gato.
    int apart(Uint32List a, Uint32List b) {
      var n = 0;
      for (var y = 205; y < 262; y++) {
        for (var x = 118; x < 172; x++) {
          if (a[y * 216 + x] != b[y * 216 + x]) n++;
        }
      }
      return n;
    }

    final states = {
      'paraguas': (state(SkyKind.rain), 4.0),
      'tormenta': (state(SkyKind.storm), 9.5),
      'calor': (state(SkyKind.clear, felt: 36), 4.0),
      'muñeco': (state(SkyKind.snow, felt: -5, hour: 18), 2.0),
      'mariposa': (state(SkyKind.clear, felt: 23), 11.0),
    };
    for (final MapEntry(key: name, value: (s, at)) in states.entries) {
      test('$name: se ve, y al acariciarlo atiende', () {
        engine.render(s, at);
        final posing = Uint32List.fromList(engine.pixels);
        final free = draw(s, at, CatPlay());
        expect(apart(free, posing), greaterThan(12));
        // Los sitios los pone el dibujo anterior.
        final cat = CatPlay();
        draw(s, at, cat);
        cat.tap(cat.left + 6, cat.top + 8);
        expect(cat.petted, isTrue);
        expect(apart(draw(s, at, cat), free), greaterThan(12));
      });
    }

    test('sin animaciones ninguno se mueve', () {
      for (final MapEntry(key: name, value: (s, at)) in states.entries) {
        if (name == 'mariposa') continue;
        final a = draw(s, at, CatPlay()..still = true);
        expect(draw(s, at, CatPlay()..still = true), a, reason: name);
      }
      // La mariposa ni siquiera viene.
      final (s, at) = states['mariposa']!;
      engine.render(s, at);
      final posing = Uint32List.fromList(engine.pixels);
      expect(apart(draw(s, at, CatPlay()..still = true), posing), lessThan(12));
    });

    test('el muñeco crece con las horas', () {
      int snow(double hour) {
        final s = state(SkyKind.snow, felt: -5, hour: hour);
        engine.render(s, 2);
        final posing = Uint32List.fromList(engine.pixels);
        return apart(draw(s, 2, CatPlay()), posing);
      }

      expect(snow(17), greaterThan(snow(9)));
    });

    test('la mascota se mueve sin saltos y cierra cada vuelta', () {
      final across = petSheet.$1, one = petWidth * petHeight;
      for (final (name, s) in [
        ('día', state(SkyKind.cloudy, hour: 12)),
        ('mañana', state(SkyKind.cloudy, hour: 8.5)),
        ('noche', state(SkyKind.clear, hour: 23)),
      ]) {
        final sheet = petStrip(s);
        double change(PetMood mood, int a, int b) {
          var n = 0;
          for (var y = 0; y < petHeight; y++) {
            final row = (mood.index * petHeight + y) * across;
            for (var x = 0; x < petWidth; x++) {
              if (sheet[row + a * petWidth + x] !=
                  sheet[row + b * petWidth + x]) {
                n++;
              }
            }
          }
          return n / one;
        }

        for (final mood in PetMood.values) {
          for (var i = 0; i < petFrames; i++) {
            expect(
              change(mood, i, (i + 1) % petFrames),
              lessThan(.12),
              reason: '$name, ${mood.name}, imagen $i',
            );
          }
        }
      }
    });

    test('la mascota no pide nada dormida ni con tormenta', () {
      expect(petAsks(state(SkyKind.cloudy, hour: 12)), isTrue);
      expect(petAsks(state(SkyKind.cloudy, hour: 15)), isFalse);
      expect(petAsks(state(SkyKind.clear, hour: 23)), isFalse);
      expect(petAsks(state(SkyKind.storm, hour: 12)), isFalse);
    });

    test('tranquilo, en la calma solo mueve la cola', () {
      final across = petSheet.$1;
      for (final (name, s) in [
        ('saludo', state(SkyKind.cloudy, hour: 8.5)),
        ('mariposa', state(SkyKind.clear, felt: 23)),
        ('miradas', state(SkyKind.cloudy, felt: 12, hour: 17)),
      ]) {
        expect(petCalm(s), isTrue, reason: name);
        final strip = petStrip(s, moods: const [PetMood.rest]);
        // Lo que cambia respecto a la primera imagen, con la cola aparte.
        int moved(int i) {
          var n = 0;
          for (var y = 0; y < petHeight; y++) {
            for (var x = 0; x < 74; x++) {
              if (strip[y * across + x] !=
                  strip[y * across + i * petWidth + x]) {
                n++;
              }
            }
          }
          return n;
        }

        for (var i = 1; i < 4; i++) {
          expect(moved(i), 0, reason: '$name, imagen $i');
        }
        expect(moved(6), greaterThan(12), reason: name);
      }
      for (final (name, s) in [
        ('lluvia', state(SkyKind.rain)),
        ('tormenta', state(SkyKind.storm)),
        ('nieve', state(SkyKind.snow, felt: 3)),
        ('calor', state(SkyKind.clear, felt: 36)),
        ('dormido', state(SkyKind.clear, hour: 23)),
      ]) {
        expect(petCalm(s), isFalse, reason: name);
      }
    });

    test('se dice lo que viene al tocar el aire', () {
      expect(petLure(state(SkyKind.clear)), isNull);
      expect(petLure(state(SkyKind.clear, hour: 23)), 'firefly');
      expect(petLure(state(SkyKind.rain, hour: 23)), 'drop');
      expect(petLure(state(SkyKind.snow, felt: -5)), 'flake');
    });

    test('el widget cuenta cada estado con imágenes distintas', () {
      for (final MapEntry(key: name, value: (s, _)) in states.entries) {
        final strip = petStrip(s);
        final across = petSheet.$1;
        int differ(int a, int b) {
          var n = 0;
          for (var y = 0; y < petHeight; y++) {
            for (var x = 0; x < petWidth; x++) {
              if (strip[y * across + a * petWidth + x] !=
                  strip[y * across + b * petWidth + x]) {
                n++;
              }
            }
          }
          return n;
        }

        expect(differ(0, 6), greaterThan(12), reason: name);
        expect(strip.toSet().length, lessThanOrEqualTo(5), reason: name);
      }
    });
  });
}

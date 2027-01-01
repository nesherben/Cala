import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/festive_store.dart';
import 'data/landscape_store.dart';
import 'data/lcd_store.dart';
import 'data/towns_store.dart';
import 'data/place_store.dart';
import 'data/wallpaper_look.dart';
import 'data/weather_cache.dart';
import 'domain/city_time.dart';
import 'domain/forecast.dart';
import 'domain/landscape.dart';
import 'domain/scene_mapping.dart';
import 'scene/lcd.dart';
import 'scene/scene_params.dart';
import 'scene/wallpaper_motion.dart';
import 'ui/providers.dart';

/// Lo arranca `WallpaperMotion.kt`, sin pantalla, mientras el fondo animado está a la vista.
/// Dibuja las imágenes y se las pasa; ni pide la previsión ni avisa de nada.
void runWallpaper() {
  WidgetsFlutterBinding.ensureInitialized();
  final box = ProviderContainer();
  const channel = MethodChannel('cala/wallpaper');
  const frames = BasicMessageChannel('cala/wallpaper/frames', BinaryCodec());
  final live = LiveWallpaper(
    look: box.read(wallpaperLookProvider),
    places: box.read(placeStoreProvider),
    festive: box.read(festiveStoreProvider),
    landscape: box.read(landscapeStoreProvider),
    lcd: box.read(lcdStoreProvider),
    towns: box.read(townsStoreProvider),
    cache: box.read(weatherCacheProvider),
    clock: box.read(clockProvider),
    // Contesta cuando ya la ha copiado.
    show: frames.send,
  );
  channel.setMethodCallHandler((call) async {
    switch (call.method) {
      case 'show':
        final [w as int, h as int] = call.arguments as List;
        await live.start(w, h);
      case 'hide':
        live.stop();
      case 'reload':
        await live.reload();
    }
  });
  unawaited(channel.invokeMethod<void>('ready'));
}

class LiveWallpaper {
  LiveWallpaper({
    required this._look,
    required this._places,
    required this._festive,
    required this._landscape,
    required this._lcd,
    required this._towns,
    required this._cache,
    required this._clock,
    required this._show,
  });

  final WallpaperLookStore _look;
  final PlaceStore _places;
  final FestiveStore _festive;
  final LandscapeStore _landscape;
  final LcdStore _lcd;
  final TownsStore _towns;
  final WeatherCache _cache;
  final DateTime Function() _clock;
  final Future<void> Function(ByteData frame) _show;

  WallpaperMotion? _motion;
  Timer? _timer;
  bool _busy = false;

  /// La escena propia o, si no, de dónde sale la de cada hora.
  SceneParams? _own;
  ({
    Forecast forecast,
    bool festive,
    LandscapeChoice land,
    WallpaperDesign? design,
  })?
  _source;

  /// La de ahora y hasta cuándo vale.
  SceneParams? _scene;
  DateTime? _until;

  bool get isMoving => _timer != null;

  Future<void> start(int width, int height) async {
    if (_motion?.width != width || _motion?.height != height) {
      _motion = WallpaperMotion(width, height);
    }
    _timer ??= Timer.periodic(WallpaperMotion.interval, (_) => _step());
    if (_own == null && _source == null) await reload();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Hay previsión nueva, otra ciudad u otra escena elegida.
  Future<void> reload() async {
    lcd = await _lcd.read();
    townsOn = await _towns.read();
    final look = await _look.read(), own = look.own;
    final stored = own == null ? await _places.read() : null;
    final forecast = stored == null
        ? null
        : await _cache.read(stored.all[stored.active]);
    _source = forecast == null
        ? null
        : (
            forecast: forecast,
            festive: await _festive.read(),
            land: await _landscape.read(),
            design: look.linked,
          );
    _own = own;
    _until = null;
  }

  Future<void> _step() async {
    final scene = _now(), motion = _motion;
    // Nunca dos a la vez: si el móvil no llega, se salta alguna.
    if (_busy || scene == null || motion == null) return;
    _busy = true;
    try {
      final frame = motion.step(
        scene,
        WallpaperMotion.interval.inMilliseconds / 1000,
      );
      await _show(packFrame(frame));
    } finally {
      _busy = false;
    }
  }

  SceneParams? _now() {
    if (_own case final own?) return own;
    final source = _source;
    if (source == null) return null;
    final now = _clock().toUtc(), until = _until;
    const hour = Duration(hours: 1);
    if (until == null ||
        !now.isBefore(until) ||
        now.isBefore(until.subtract(hour))) {
      final (scene, end) = sceneAt(
        source.forecast,
        now,
        festive: source.festive,
        landscape: source.land,
        design: source.design,
      );
      _scene = scene;
      _until = end;
    }
    return _scene;
  }
}

/// La escena de la hora [now] y cuándo acaba. Pasada la previsión, la última de una hora
/// igual, como hace `CalaWallpaper.kt` con las imágenes.
(SceneParams?, DateTime) sceneAt(
  Forecast f,
  DateTime now, {
  required bool festive,
  required LandscapeChoice landscape,
  WallpaperDesign? design,
}) {
  final city = CityTime(f.place.timezone);
  SceneParams? scene;
  var end = now.add(const Duration(minutes: 1));
  for (final day in f.days) {
    for (final slot in city.slots(day.date, f.hours)) {
      final passed = now.difference(slot.timeUtc);
      if (slot.point == null || passed.isNegative) continue;
      final inside = passed.inMilliseconds % Duration.millisecondsPerDay;
      if (inside >= Duration.millisecondsPerHour) continue;
      final real = sceneFor(
        city,
        f.place,
        day,
        slot,
        feast: festive ? feastAt(city, f.place, day) : null,
        land: landscapeOf(f, landscape, day.date),
      ).bare;
      scene = design == null ? real : designedScene(real, f, day.date, design);
      end = now.add(
        Duration(milliseconds: Duration.millisecondsPerHour - inside),
      );
    }
  }
  return (scene, end);
}

/// Como lo lee el lado nativo, en enteros de 32 bits: cuántos detalles hay, los cinco
/// colores, los detalles de cinco en cinco (sitio en medias celdas, el del punto y su color)
/// y los puntos de la escena, en RGBA. Se escribe siempre en el mismo sitio: vale hasta la
/// siguiente.
ByteData packFrame(WallpaperFrame frame) {
  final (:pixels, :details, :colors) = frame;
  final size = 6 + details.length * 5 + pixels.length;
  if (_packed.length < size) _packed = Uint32List(size + 500);
  final out = _packed;
  out[0] = details.length;
  for (var i = 0; i < 5; i++) {
    out[1 + i] = colors.argb[i];
  }
  var at = 6;
  for (final d in details) {
    out[at++] = (d.x * 2).round();
    out[at++] = (d.y * 2).round();
    out[at++] = d.dx;
    out[at++] = d.dy;
    out[at++] = d.ink;
  }
  out.setAll(at, pixels);
  return ByteData.sublistView(out, 0, size);
}

var _packed = Uint32List(0);

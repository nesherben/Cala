import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/units.dart';
import '../../data/sound_player.dart';
import '../../domain/air.dart';
import '../../domain/feast.dart';
import '../../domain/landscape.dart';
import '../../domain/sky_kind.dart';
import '../../scene/lcd.dart';
import '../../scene/palettes.dart';
import '../../scene/scene_colors.dart';
import '../home/feast_controller.dart';
import '../home/home_controller.dart';
import '../home/home_screen.dart';
import '../home/landscape_controller.dart';
import '../providers.dart';
import '../sound/sound_controller.dart';
import '../units/units_controller.dart';
import '../widgets/pixel_options.dart';
import '../widgets/scene_theme.dart';
import 'test_lab.dart';

void openTester(NavigatorState navigator) => navigator.push(
  MaterialPageRoute<void>(builder: (_) => const TesterScreen()),
);

/// La aplicación de verdad con un tiempo inventado, y un panel para cambiarlo. Todo
/// ocurre aparte: no toca las ciudades, las unidades ni la previsión guardadas. Es
/// solo para probar, así que sus textos no se traducen.
class TesterScreen extends ConsumerStatefulWidget {
  const TesterScreen({super.key});

  @override
  ConsumerState<TesterScreen> createState() => _TesterScreenState();
}

class _TesterScreenState extends ConsumerState<TesterScreen> {
  static const _tourStep = Duration(milliseconds: 2500);
  static const _tourHours = [9, 14, 19, 23];

  final _lab = TestLab();
  final _colors = ValueNotifier(SceneColors(ScenePalette.night.shown));
  late ProviderContainer _app = _newApp(ref.read(unitsProvider));
  var _navigator = GlobalKey<NavigatorState>();
  bool _open = true, _still = false, _empty = false, _update = false;
  double _letters = 1;
  Timer? _tour;
  int _step = 0;
  String? _note;

  ProviderContainer _newApp(Units units) => ProviderContainer(
    overrides: [
      clockProvider.overrideWithValue(_lab.now),
      repositoryProvider.overrideWithValue(TestRepository(_lab)),
      geocodingProvider.overrideWithValue(TestGeocoding(_lab)),
      locationProvider.overrideWithValue(TestLocationService(_lab)),
      placeStoreProvider.overrideWithValue(TestPlaceStore(empty: _empty)),
      unitsStoreProvider.overrideWithValue(TestUnitsStore(units)),
      shareStoreProvider.overrideWithValue(TestShareStore()),
      festiveStoreProvider.overrideWithValue(TestFestiveStore()),
      lcdStoreProvider.overrideWithValue(TestLcdStore()),
      townsStoreProvider.overrideWithValue(TestTownsStore()),
      landscapeStoreProvider.overrideWithValue(TestLandscapeStore()),
      forcedLandscapeProvider.overrideWith((_) => _lab.landscape),
      diaryStoreProvider.overrideWithValue(TestDiaryStore(_lab)),
      appLinkProvider.overrideWithValue(TestAppLink()),
      // Los de verdad no se tocan desde las pruebas.
      placedWidgetsProvider.overrideWith((_) async => const []),
      weatherAlertsProvider.overrideWithValue(TestWeatherAlerts()),
      weatherNoticeProvider.overrideWithValue(TestWeatherNotice()),
      forcedFeastProvider.overrideWith(
        (_) => switch (_lab.feast) {
          final feast? => (feast: feast, day: 1),
          _ => null,
        },
      ),
      soundStoreProvider.overrideWithValue(
        TestSoundStore(ref.read(soundProvider)),
      ),
      widgetPublisherProvider.overrideWithValue(TestPublisher()),
      wallpaperInfoProvider.overrideWith((_) async => null),
      widgetCitiesProvider.overrideWithValue(TestWidgetCities()),
      updaterProvider.overrideWithValue(_update ? TestUpdater() : null),
    ],
  );

  late final SoundPlayer _player;
  final _wasLcd = lcd, _wasTowns = townsOn;

  void _reland(VoidCallback change) {
    setState(change);
    _app.invalidate(forcedLandscapeProvider);
  }

  @override
  void initState() {
    super.initState();
    _player = ref.read(soundPlayerProvider)..lend(true);
  }

  @override
  void dispose() {
    _tour?.cancel();
    _player.lend(false);
    // Lo que se pruebe aquí no se queda.
    lcd = _wasLcd;
    townsOn = _wasTowns;
    _colors.dispose();
    // Cuando ya no quede nada en pantalla que lo use.
    Future.microtask(_app.dispose);
    super.dispose();
  }

  HomeController get _home => _app.read(homeProvider.notifier);

  /// Abre la aplicación desde cero, con ciudad o como la primera vez.
  void _restart({required bool empty, bool update = false}) {
    final old = _app;
    setState(() {
      _stopTour();
      _empty = empty;
      _update = update;
      // Con las unidades que se hubieran elegido dentro.
      _app = _newApp(old.read(unitsProvider));
      _navigator = GlobalKey();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _change(VoidCallback change) {
    setState(change);
    if (_app.read(homeProvider).place != null) unawaited(_home.refresh());
  }

  void _stopTour() {
    _tour?.cancel();
    _tour = null;
  }

  /// Todos los cielos, cada uno a cuatro horas del día.
  void _toggleTour() {
    if (_tour != null) return setState(_stopTour);
    _step = 0;
    setState(() => _tour = Timer.periodic(_tourStep, (_) => _nextStep()));
    _nextStep();
  }

  Future<void> _nextStep() async {
    final step = _step++;
    final kinds = SkyKind.values;
    setState(() {
      _lab
        ..setSky(kinds[step ~/ _tourHours.length % kinds.length])
        ..temperature = _lab.sky == SkyKind.snow ? -3 : 12.0 + step % 5 * 4;
    });
    if (_app.read(homeProvider).place == null) return;
    final app = _app;
    await _home.refresh();
    if (!mounted || app != _app) return;
    _home.selectSlot(_tourHours[step % _tourHours.length]);
  }

  /// Los de verdad: el widget y el icono del móvil, con el tiempo inventado.
  Future<void> _toPhone() async {
    setState(() => _note = 'Preparando');
    await ref
        .read(widgetPublisherProvider)
        .publish(
          _lab.forecast(TestLab.place, DateTime.now().toUtc()),
          ref.read(unitsProvider),
        );
    if (!mounted) return;
    setState(
      () => _note =
          'Listo. Sal a la pantalla de inicio para verlos. Al volver a Cala se '
          'recuperan los tuyos.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return UncontrolledProviderScope(
      container: _app,
      child: SceneTheme(
        notifier: _colors,
        child: Builder(
          builder: (context) => Material(
            color: SceneTheme.of(context).back,
            child: Column(
              children: [
                Expanded(
                  child: MediaQuery(
                    data: media.copyWith(
                      padding: media.padding.copyWith(bottom: 0),
                      disableAnimations: _still || media.disableAnimations,
                      textScaler: _letters == 1
                          ? media.textScaler
                          : TextScaler.linear(_letters),
                    ),
                    child: ClipRect(
                      // Con navegador y avisos propios, nada de lo que se abra
                      // dentro llega a la aplicación de verdad.
                      child: NavigatorPopHandler<Object?>(
                        onPopWithResult: (_) =>
                            _navigator.currentState?.maybePop(),
                        child: ScaffoldMessenger(
                          key: ObjectKey(_app),
                          child: Navigator(
                            key: _navigator,
                            onGenerateRoute: (_) => MaterialPageRoute<void>(
                              builder: (_) => const HomeScreen(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _panel(context, media),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel(BuildContext context, MediaQueryData media) {
    final t = SceneTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.text, width: 3)),
      ),
      padding: EdgeInsets.fromLTRB(12, 4, 12, media.padding.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              PixelButton(
                _open ? 'Ocultar panel' : 'Panel TEST',
                onPressed: () => setState(() => _open = !_open),
              ),
              PixelButton(
                _tour == null ? 'Recorrido' : 'Parar recorrido',
                onPressed: _toggleTour,
              ),
              PixelButton('Salir', onPressed: () => Navigator.pop(context)),
            ],
          ),
          if (_open)
            SizedBox(
              height: media.size.height * .34,
              child: SingleChildScrollView(
                // Las mismas unidades que se ven arriba, en la aplicación.
                child: Consumer(
                  builder: (context, ref, _) =>
                      _controls(t, ref.watch(unitsProvider)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _controls(Tones t, Units units) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _title(t, 'Cielo'),
      PixelOptions<SkyKind?>(
        const [...SkyKind.values, null],
        chosen: _lab.sky,
        label: (s) => s?.label ?? 'Variado',
        onChoose: (s) => _change(() {
          _stopTour();
          _lab.setSky(s);
        }),
      ),
      Consumer(
        builder: (context, ref, _) {
          final view = ref.watch(homeProvider.select((s) => s.view));
          if (view == null) return const SizedBox.shrink();
          return _slider(
            t,
            'Hora: ${view.slot.hour}:00',
            view.slotIndex.toDouble(),
            0,
            view.slots.length - 1,
            (v) {
              if (_tour != null) setState(_stopTour);
              _home.selectSlot(v.round());
            },
          );
        },
      ),
      _slider(
        t,
        'Temperatura media: ${units.temperatureOf(_lab.temperature)}',
        _lab.temperature,
        -30,
        50,
        (v) => _change(() => _lab.temperature = v),
      ),
      _slider(
        t,
        'Nubes: ${_lab.cloud.round()} %',
        _lab.cloud,
        0,
        100,
        // Con el cielo variado, cada uno lleva las suyas.
        _lab.sky == null ? null : (v) => _change(() => _lab.cloud = v),
      ),
      _slider(
        t,
        'Viento: ${units.speed(_lab.wind)}',
        _lab.wind,
        0,
        100,
        (v) => _change(() => _lab.wind = v),
      ),
      _slider(
        t,
        'Viento ${tr.windFrom((_lab.windFrom / 45).round() % 8)}',
        _lab.windFrom / 45,
        0,
        7,
        (v) => _change(() => _lab.windFrom = v.round() * 45),
      ),
      _slider(
        t,
        'Olas: ${units.wave(_lab.wave)}',
        _lab.wave,
        0,
        5,
        (v) => _change(() => _lab.wave = v),
      ),
      _slider(
        t,
        'Lluvia, si llueve: ${units.amount(_lab.rain)}',
        _lab.rain,
        0,
        10,
        (v) => _change(() => _lab.rain = v),
      ),
      _slider(
        t,
        'Humedad: ${_lab.humidity.round()} %',
        _lab.humidity,
        0,
        100,
        (v) => _change(() => _lab.humidity = v),
      ),
      _slider(
        t,
        'Aire: ${_lab.aqi.round()} ${tr.airLevel(airBand(_lab.aqi))}',
        _lab.aqi,
        0,
        150,
        (v) => _change(() => _lab.aqi = v),
      ),
      _slider(
        t,
        'Polen: ${tr.pollenLevel(_lab.pollen)}',
        _lab.pollen.toDouble(),
        0,
        3,
        (v) => _change(() => _lab.pollen = v.round()),
      ),
      _slider(
        t,
        'Luna: dentro de ${_lab.days} días',
        _lab.days.toDouble(),
        0,
        29,
        (v) => _change(() => _lab.days = v.round()),
      ),
      _title(t, 'Paisaje'),
      PixelOptions<LandKind?>(
        const [null, ...LandKind.values],
        chosen: _lab.land,
        label: (k) => k == null
            ? 'El de los ajustes'
            : tr.landscapeName(
                LandscapeChoice.values.firstWhere((c) => c.kind == k),
              ),
        onChoose: (k) => _reland(() => _lab.land = k),
      ),
      if (_lab.land case final kind? when kind != LandKind.cove) ...[
        const SizedBox(height: 8),
        if (kind == LandKind.city) ...[
          PixelOptions<Town?>(
            const [null, ...Town.values],
            chosen: _lab.town,
            label: (c) => switch (c) {
              null => 'Cualquiera',
              Town.paris => 'París',
              Town.newYork => 'Nueva York',
              Town.tokyo => 'Tokio',
              Town.london => 'Londres',
              Town.cairo => 'El Cairo',
              Town.rome => 'Roma',
              Town.sanFrancisco => 'San Francisco',
              Town.rio => 'Río',
              Town.venice => 'Venecia',
              Town.istanbul => 'Estambul',
              Town.moscow => 'Moscú',
              Town.athens => 'Atenas',
              Town.beijing => 'Pekín',
              Town.amsterdam => 'Ámsterdam',
              Town.barcelona => 'Barcelona',
              Town.berlin => 'Berlín',
              Town.prague => 'Praga',
              Town.madrid => 'Madrid',
              Town.lisbon => 'Lisboa',
              Town.hongKong => 'Hong Kong',
              Town.bangkok => 'Bangkok',
              Town.kyoto => 'Kioto',
              Town.jerusalem => 'Jerusalén',
              Town.dubai => 'Dubái',
              Town.capeTown => 'Ciudad del Cabo',
              Town.seville => 'Sevilla',
              Town.granada => 'Granada',
              Town.florence => 'Florencia',
              Town.budapest => 'Budapest',
              Town.edinburgh => 'Edimburgo',
              Town.copenhagen => 'Copenhague',
              Town.lucerne => 'Lucerna',
              Town.agra => 'Agra',
              Town.marrakech => 'Marrakech',
              Town.mexicoCity => 'Ciudad de México',
              Town.sydney => 'Sídney',
              Town.washington => 'Washington',
              Town.vienna => 'Viena',
              Town.krakow => 'Cracovia',
              Town.bergen => 'Bergen',
              Town.quebec => 'Quebec',
              Town.havana => 'La Habana',
              Town.cartagena => 'Cartagena de Indias',
              Town.cusco => 'Cuzco',
              Town.buenosAires => 'Buenos Aires',
              Town.kathmandu => 'Katmandú',
              Town.samarkand => 'Samarcanda',
              Town.hanoi => 'Hanói',
              Town.seoul => 'Seúl',
              Town.zanzibar => 'Zanzíbar',
            },
            onChoose: (c) => _reland(() => _lab.town = c),
          ),
          const SizedBox(height: 8),
          PixelOptions(
            const [false, true],
            chosen: _lab.coast,
            label: (c) => c ? 'Con mar' : 'Con río',
            onChoose: (c) => _reland(() => _lab.coast = c),
          ),
          const SizedBox(height: 8),
          PixelOptions(
            LandStyle.values,
            chosen: _lab.style,
            label: (s) => switch (s) {
              LandStyle.south => 'Sur',
              LandStyle.north => 'Norte',
              LandStyle.east => 'Oriente',
              LandStyle.asia => 'Asia',
              LandStyle.america => 'América',
            },
            onChoose: (s) => _reland(() => _lab.style = s),
          ),
        ],
        _slider(
          t,
          'Gente: ${const ['aldea', 'pueblo', 'ciudadela', 'urbe', 'gran capital'][_lab.people]}',
          _lab.people.toDouble(),
          0,
          4,
          (v) => _reland(() => _lab.people = v.round()),
        ),
        if (kind == LandKind.mountain)
          _slider(
            t,
            'Altura: ${_lab.height}',
            _lab.height.toDouble(),
            0,
            2,
            (v) => _reland(() => _lab.height = v.round()),
          ),
        PixelOptions(
          Season.values,
          chosen: _lab.season,
          label: (s) =>
              const ['Primavera', 'Verano', 'Otoño', 'Invierno'][s.index],
          onChoose: (s) => _reland(() => _lab.season = s),
        ),
      ],
      _title(t, 'Fiesta o estación'),
      PixelOptions<Feast?>(
        const [null, ...Feast.values],
        chosen: _lab.feast,
        label: (f) => f == null ? 'La del día' : tr.feastName(f),
        onChoose: (f) {
          setState(() => _lab.feast = f);
          _app.invalidate(forcedFeastProvider);
        },
      ),
      _title(t, 'Sol'),
      PixelOptions(
        TestSun.values,
        chosen: _lab.sun,
        label: (s) => s.label,
        onChoose: (s) => _change(() => _lab.sun = s),
      ),
      _title(t, 'Respuesta del servicio'),
      PixelOptions(
        TestAnswer.values,
        chosen: _lab.answer,
        label: (a) => a.label,
        onChoose: (a) => _change(() => _lab.answer = a),
      ),
      _title(t, 'Si falla'),
      PixelOptions(
        const [true, false],
        chosen: _lab.saved,
        label: (s) => s ? 'Hay datos guardados' : 'No hay nada guardado',
        onChoose: (s) => _change(() => _lab.saved = s),
      ),
      _title(t, 'Ubicación del móvil'),
      PixelOptions(
        TestLocation.values,
        chosen: _lab.location,
        label: (l) => l.label,
        onChoose: (l) => setState(() => _lab.location = l),
      ),
      _title(t, 'Abrir la app de nuevo'),
      Wrap(
        spacing: 8,
        children: [
          PixelButton(
            'Con ciudad',
            framed: true,
            onPressed: () => _restart(empty: false),
          ),
          PixelButton(
            'Primera vez',
            framed: true,
            onPressed: () => _restart(empty: true),
          ),
          PixelButton(
            'Con versión nueva',
            framed: true,
            onPressed: () => _restart(empty: false, update: true),
          ),
        ],
      ),
      _title(t, 'Accesibilidad'),
      PixelOptions(
        const [false, true],
        chosen: _still,
        label: (s) => s ? 'Sin animaciones' : 'Con animaciones',
        onChoose: (s) => setState(() => _still = s),
      ),
      const SizedBox(height: 4),
      PixelOptions(
        const [1.0, 1.3, 2.0],
        chosen: _letters,
        label: (l) => l == 1 ? 'Letra normal' : 'Letra ${(l * 100).round()} %',
        onChoose: (l) => setState(() => _letters = l),
      ),
      _title(t, 'Pantalla de inicio'),
      PixelButton(
        'Enviar al widget y al icono',
        framed: true,
        onPressed: _toPhone,
      ),
      if (_note case final note?) Text(note, style: pixelText(16, t.text)),
      const SizedBox(height: 16),
    ],
  );

  Widget _title(Tones t, String text) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 4),
    child: Text(text, style: pixelText(16, t.soft)),
  );

  Widget _slider(
    Tones t,
    String label,
    double value,
    num min,
    num max,
    ValueChanged<double>? onChanged,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _title(t, label),
      Slider(
        value: value,
        min: min.toDouble(),
        max: max.toDouble(),
        divisions: (max - min).round(),
        activeColor: t.text,
        inactiveColor: t.mid,
        onChanged: onChanged,
      ),
    ],
  );
}

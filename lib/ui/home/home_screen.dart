import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../data/app_link.dart';
import '../../domain/landscape.dart';
import '../../domain/place.dart';
import '../../domain/sky_kind.dart';
import '../../domain/sky_sign.dart';
import '../../domain/sound_mix.dart';
import '../../scene/bitmaps.dart';
import '../../scene/palettes.dart';
import '../../scene/pixel_scene.dart';
import '../../scene/scene_colors.dart';
import '../../scene/scene_params.dart';
import '../backup/backup_controller.dart';
import '../diary/diary_controller.dart';
import '../diary/diary_screen.dart';
import '../launch_curtain.dart';
import '../onboarding/first_tip.dart';
import '../onboarding/onboarding_panel.dart';
import '../pin/widgets_screen.dart';
import '../providers.dart';
import '../rain/rain_alerts_controller.dart';
import '../search/search_sheet.dart';
import '../sound/sound_button.dart';
import '../sound/sound_controller.dart';
import '../update/update_controller.dart';
import '../update/update_notice.dart';
import '../wallpaper/wallpaper_screen.dart';
import '../widgets/motion.dart';
import '../widgets/scene_theme.dart';
import '../widgets/sky_icon.dart';
import 'feast_controller.dart';
import 'home_controller.dart';
import 'home_state.dart';
import 'lcd_controller.dart';
import 'refresh_strip.dart';
import 'weather_panel.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _groundCut = 16.0;

  /// Donde empiezan los textos, y la temperatura con ellos.
  static const _margin = 18.0;

  /// El botón centra su texto en 48 dp: el nombre baja un poco para quedar a su
  /// altura.
  static const _headerTop = 6.0;

  final _colors = ValueNotifier(SceneColors(ScenePalette.day.shown));
  final _headerKey = GlobalKey();
  final _scroll = ScrollController();
  late final AppLifecycleListener _lifecycle;
  double _headerBottom = 0;
  bool _sceneVisible = true, _scrolled = false, _hidden = false;

  /// Actualizar tirando: cuánto, si está en ello y cómo ha ido.
  double _pull = 0;
  bool _refreshing = false;
  String? _message;
  Timer? _messageEnd, _pullEnd;

  /// Sin ciudad, la escena enseña lo que sabe hacer. Sin temperatura, para que
  /// no parezcan datos. Ordenadas para que las horas vayan casi seguidas.
  static const _demoCity = Landscape(LandKind.city, coast: true, size: 2);
  static const _demoPeaks = Landscape(LandKind.mountain, height: 2);
  static const _demoScenes = [
    (19.0, SkyKind.partly, 45.0, 10.0, Landscape.cove),
    (22.0, SkyKind.clear, 5.0, 10.0, _demoCity),
    (23.0, SkyKind.snow, 90.0, 12.0, _demoPeaks),
    (8.0, SkyKind.clear, 5.0, 6.0, _demoPeaks),
    (13.0, SkyKind.partly, 45.0, 14.0, Landscape(LandKind.country)),
    (16.0, SkyKind.storm, 95.0, 30.0, Landscape.cove),
  ];
  Timer? _demo;
  int _demoScene = 0;

  void _updateDemo({required bool on}) {
    if (!on) {
      _demo?.cancel();
      _demo = null;
      return;
    }
    _demo ??= Timer.periodic(const Duration(seconds: 4), (_) {
      // Quieta en segundo plano y con otra pantalla o la búsqueda delante.
      if (_hidden || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      setState(() => _demoScene = (_demoScene + 1) % _demoScenes.length);
    });
  }

  /// Unos diez kilómetros: con «Mi ubicación», moverse un poco no es otro sitio.
  static (int, int) _around(Place p) =>
      ((p.lat * 10).round(), (p.lon * 10).round());

  void _takeColors() {
    final scene =
        ref.read(sceneProvider) ??
        (ref.read(homeProvider).place == null
            ? _welcomeScene()
            : _emptyScene());
    final state = SceneState()..advance(scene, snap: true);
    _colors.value = SceneColors(ScenePalette.forState(state));
  }

  /// Lo apuntado desde el widget, y después su copia.
  Future<void> _refreshDiary() async {
    await ref.read(diaryProvider.notifier).refresh();
    if (mounted) await ref.read(backupProvider.notifier).catchUp();
  }

  /// Espera a que la portada esté como dice [ok]. `false` si no llega pronto.
  Future<bool> _until(bool Function(HomeState) ok) async {
    final done = Completer<bool>();
    final sub = ref.listenManual(homeProvider, (_, state) {
      if (!done.isCompleted && ok(state)) done.complete(true);
    }, fireImmediately: true);
    final limit = Timer(const Duration(seconds: 5), () {
      if (!done.isCompleted) done.complete(false);
    });
    final ready = await done.future;
    limit.cancel();
    sub.close();
    return ready && mounted;
  }

  /// Abre lo que pida un acceso rápido del icono o el widget del diario.
  Future<void> _openLink() async {
    final screen = await ref.read(appLinkProvider).take();
    if (screen == null || !mounted) return;
    switch (screen) {
      case AppScreen.diary:
        break;
      case AppScreen.search || AppScreen.widgets:
        if (!await _until((s) => !s.starting)) return;
      case AppScreen.wallpaper:
        // Sin escena no hay nada que poner de fondo.
        if (!await _until((s) => s.view != null)) return;
        if (await ref.read(wallpaperInfoProvider.future) == null) return;
    }
    if (!mounted) return;
    _takeColors();
    ref.read(homeProvider.notifier).pause();
    Navigator.of(context).popUntil((r) => r.isFirst);
    final page = switch (screen) {
      AppScreen.search => null,
      AppScreen.diary => const DiaryScreen(),
      AppScreen.widgets => const WidgetsScreen(),
      AppScreen.wallpaper => const WallpaperScreen(),
    };
    unawaited(
      page == null
          ? showSearchSheet(context, colors: _colors)
          : Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SceneTheme(notifier: _colors, child: page),
              ),
            ),
    );
    // Tapa la escena, que ya no avisará.
    LaunchCurtain.open();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_openLink());
      // Lo que no se pudo copiar la última vez. Desde aquí sigue atento al diario.
      unawaited(ref.read(backupProvider.notifier).catchUp());
    });
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.read(homeProvider.notifier).resume();
        unawaited(_openLink());
        ref.invalidate(placedWidgetsProvider);
        // El permiso se puede haber quitado en los ajustes del móvil.
        unawaited(ref.read(weatherNoticeOnProvider.notifier).refresh());
        unawaited(ref.read(weatherAlertsOnProvider.notifier).refresh());
        unawaited(ref.read(followHereProvider.notifier).refresh());
        unawaited(ref.read(batterySavingProvider.notifier).refresh());
        unawaited(ref.read(updateProvider.notifier).check());
        unawaited(_refreshDiary());
      },
      onHide: () {
        _hidden = true;
        ref.read(homeProvider.notifier).pause();
      },
      onShow: () => _hidden = false,
    );
  }

  @override
  void dispose() {
    _demo?.cancel();
    _pullEnd?.cancel();
    _messageEnd?.cancel();
    _lifecycle.dispose();
    _scroll.dispose();
    _colors.dispose();
    super.dispose();
  }

  /// La temperatura va dentro de la imagen: hay que saber dónde acaban los
  /// textos, que crecen con la letra del sistema.
  void _measureHeader() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = _headerKey.currentContext?.findRenderObject() as RenderBox?;
      if (!mounted || box == null) return;
      final bottom =
          MediaQuery.paddingOf(context).top + _headerTop + box.size.height;
      if ((bottom - _headerBottom).abs() > .5) {
        setState(() => _headerBottom = bottom);
      }
    });
  }

  Future<void> _refresh() async {
    final home = ref.read(homeProvider.notifier)..pause();
    _messageEnd?.cancel();
    setState(() {
      _pull = 0;
      _refreshing = true;
      _message = null;
    });
    String? message;
    try {
      message = await home.refresh();
    } finally {
      if (mounted) {
        setState(() {
          _refreshing = false;
          _message = message;
        });
        _messageEnd = Timer(
          const Duration(seconds: 4),
          () => setState(() => _message = null),
        );
      }
    }
  }

  /// Sigue al dedo mientras se tira desde arriba.
  void _follow(ScrollNotification n) {
    if (_refreshing || ref.read(homeProvider).place == null) return;
    var pull = _pull;
    if (n is OverscrollNotification && n.dragDetails != null) {
      // Lo mismo que pide `RefreshIndicator` para darlo por bueno.
      pull = (pull - n.overscroll / (n.metrics.viewportDimension / 6)).clamp(
        0.0,
        1.0,
      );
    } else if (n is ScrollUpdateNotification && n.metrics.pixels > 0 ||
        // Si se ha tirado del todo, sigue abierta hasta que empiece.
        n is ScrollEndNotification && _pull < 1) {
      pull = 0;
    }
    if (n is ScrollEndNotification && pull == 1) {
      // Si se tira otra vez cuando la fila anterior aún se cierra, no empieza nada.
      _pullEnd?.cancel();
      _pullEnd = Timer(const Duration(milliseconds: 500), () {
        if (mounted && !_refreshing && _pull > 0) setState(() => _pull = 0);
      });
    } else if (n is OverscrollNotification) {
      _pullEnd?.cancel();
    }
    if (pull != _pull) {
      setState(() {
        _pull = pull;
        _message = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Con otra pantalla delante, la cala de aquí no se pinta y no pasa sus colores.
    ref.listen(sceneProvider, (_, _) {
      if (!(ModalRoute.of(context)?.isCurrent ?? true)) _takeColors();
    });
    // Detrás de «Ajustes» no llega ninguna paleta nueva.
    ref.listen(lcdProvider, (_, _) => _takeColors());
    // Al elegir la primera ciudad, la pantalla nueva empieza por arriba.
    ref.listen(homeProvider.select((s) => s.place == null), (_, none) {
      if (!none && _scroll.hasClients) _scroll.jumpTo(0);
    });
    // Atento desde la bienvenida: la tarjeta sale con la primera ciudad.
    ref.listen(firstTipProvider, (_, _) {});
    final state = ref.watch(homeProvider);
    final height = (MediaQuery.sizeOf(context).height * .58).clamp(
      360.0,
      620.0,
    );
    // Al cambiar la letra del sistema hay que volver a medir.
    MediaQuery.textScalerOf(context);
    _measureHeader();
    final welcome = !state.starting && state.place == null;
    _updateDemo(on: welcome && !MediaQuery.disableAnimationsOf(context));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Iconos claros: arriba, el cielo es siempre de tono medio u oscuro. Al
      // desplazar, los protege la franja.
      value: SystemUiOverlayStyle.light.copyWith(
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: SceneTheme(
        notifier: _colors,
        child: Builder(
          builder: (context) {
            final t = SceneTheme.of(context);
            return Scaffold(
              backgroundColor: t.back,
              body: Listener(
                onPointerDown: (_) =>
                    ref.read(homeProvider.notifier).touch(down: true),
                onPointerUp: (_) =>
                    ref.read(homeProvider.notifier).touch(down: false),
                onPointerCancel: (_) =>
                    ref.read(homeProvider.notifier).touch(down: false),
                child: Stack(
                  children: [
                    RefreshIndicator.noSpinner(
                      onStatusChange: (s) {
                        if (_pull > 0 &&
                            (s == null ||
                                s == RefreshIndicatorStatus.canceled)) {
                          setState(() => _pull = 0);
                        }
                      },
                      onRefresh: _refresh,
                      notificationPredicate: (n) =>
                          n.depth == 0 && state.place != null,
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (n) {
                          if (n.depth == 0) {
                            _follow(n);
                            final visible = n.metrics.pixels < height;
                            final scrolled = n.metrics.pixels > 8;
                            if (visible != _sceneVisible ||
                                scrolled != _scrolled) {
                              setState(() {
                                _sceneVisible = visible;
                                _scrolled = scrolled;
                              });
                            }
                          }
                          return false;
                        },
                        child: SingleChildScrollView(
                          controller: _scroll,
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // El suelo de la escena es del mismo color que el panel: se
                              // recorta para que la semana quepa sin desplazar.
                              SizedBox(
                                height: height - _groundCut,
                                child: ClipRect(
                                  child: OverflowBox(
                                    alignment: Alignment.topCenter,
                                    minHeight: height,
                                    maxHeight: height,
                                    child: _scene(context, state),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  18,
                                  0,
                                  18,
                                  20 + MediaQuery.paddingOf(context).bottom,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    RefreshStrip(
                                      pull: _pull,
                                      busy: _refreshing,
                                      message: _message,
                                      night: _isNight(state),
                                    ),
                                    if (!state.starting) const UpdateNotice(),
                                    _panel(context, state),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_scrolled)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: MediaQuery.paddingOf(context).top,
                        child: IgnorePointer(child: ColoredBox(color: t.back)),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  bool _isNight(HomeState state) {
    final s = ref.watch(sceneProvider) ?? _emptyScene();
    return s.hour < s.sunrise || s.hour >= s.sunset;
  }

  Widget _panel(BuildContext context, HomeState state) {
    final view = state.view;
    if (view != null) {
      // Otra ciudad entra de nuevo.
      final p = view.forecast.place;
      return Appear(
        key: ValueKey((p.lat, p.lon)),
        child: WeatherPanel(state: state, view: view),
      );
    }
    if (state.starting) return const SizedBox.shrink();
    if (state.place == null) return const Appear(child: OnboardingPanel());
    if (state.failure != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FailureNotice(state: state),
            PanelFooter(state: state),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }

  /// Sin datos: cielo despejado a la hora del móvil.
  SceneParams _emptyScene() => SceneParams(
    hour: ref.read(clockProvider)().toLocal().hour.toDouble(),
    sky: SkyKind.clear,
    cloud: 5,
    windKmh: 10,
    sunrise: 7.5,
    sunset: 19.5,
  );

  SceneParams _welcomeScene() {
    final (hour, sky, cloud, wind, land) = _demoScenes[_demoScene];
    return SceneParams(
      hour: hour,
      sky: sky,
      cloud: cloud,
      windKmh: wind,
      sunrise: 7.5,
      sunset: 19.5,
      land: land,
    );
  }

  Widget _scene(BuildContext context, HomeState state) {
    final view = state.view, place = state.place;
    final subtitle = view != null
        ? view.skyLabel
        : place == null
        ? tr.tagline
        : state.failure != null
        ? tr.noData
        : tr.loading;
    final scene = ref.watch(sceneProvider);
    final degrees = scene?.temperature;
    // Suena lo mismo que se ve. Sin previsión, nada.
    ref
        .read(soundPlayerProvider)
        .play(
          scene != null && ref.watch(soundProvider)
              ? soundMix(scene, celsius: view?.slot.point?.temp)
              : const {},
        );
    // Aún no se sabe qué ciudad es: mejor nada que una cala que no es la suya.
    if (state.starting) return const SizedBox.expand();
    return Stack(
      fit: StackFit.expand,
      children: [
        Semantics(
          image: true,
          label: tr.sceneLabel(scene?.land.kind ?? LandKind.cove),
          child: TickerMode(
            enabled: _sceneVisible,
            child: PixelScene(
              playful: true,
              params:
                  scene ?? (place == null ? _welcomeScene() : _emptyScene()),
              place: scene == null || place == null ? null : _around(place),
              onReady: LaunchCurtain.open,
              temperatureTop: _headerBottom + 10,
              temperatureLeft: _margin,
              onPalette: (p) {
                // Tapada, se queda a medio cambiar: entonces manda [_takeColors].
                if (ModalRoute.of(context)?.isCurrent ?? true) {
                  _colors.value = SceneColors(p);
                }
              },
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + _headerTop,
          left: _margin,
          right: 8,
          child: _header(
            context,
            state,
            subtitle,
            degrees,
            _signOf(view, scene),
          ),
        ),
      ],
    );
  }

  /// El dibujo del tiempo de la hora que se mira, el mismo que en los widgets.
  static SkySign? _signOf(ForecastView? view, SceneParams? scene) {
    final point = view?.point;
    if (point == null || scene == null) return null;
    final middle = scene.hour + .5;
    return SkySign.ofHour(
      point,
      dark: middle < scene.sunrise || middle > scene.sunset,
    );
  }

  Widget _header(
    BuildContext context,
    HomeState state,
    String subtitle,
    int? degrees,
    SkySign? sign,
  ) {
    final t = SceneTheme.of(context), place = state.place;
    final outline = pixelOutline(t.back),
        scaler = MediaQuery.textScalerOf(context);
    final name = place?.name ?? 'Cala';
    // TalkBack lo lee todo junto, desde el nombre.
    final title = Semantics(
      header: true,
      child: Text(
        name,
        semanticsLabel: [
          name,
          if (place?.spot != null) tr.myLocation,
          if (degrees != null) tr.degrees(degrees),
          subtitle,
        ].join(', '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        // Ya es grande: si creciera como el resto, no cabría.
        textScaler: scaler.clamp(maxScaleFactor: 1.3),
        style: pixelText(27, t.text).copyWith(height: 1.1, shadows: outline),
      ),
    );
    final details = [
      if (place?.spot != null)
        Text(
          tr.myLocation,
          style: pixelText(15, t.text).copyWith(shadows: outline),
        ),
      const SizedBox(height: 2),
      Swap(
        (subtitle, sign),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            if (sign != null)
              // A la altura de la primera línea, y crece con la letra.
              SizedBox(
                height: scaler.scale(18) * 1.25,
                child: Center(
                  widthFactor: 1,
                  child: PixelIcon(
                    signBitmaps[sign]!,
                    color: t.text,
                    outline: t.back,
                    size: scaler.scale(18),
                  ),
                ),
              ),
            Flexible(
              child: Text(
                subtitle,
                style: pixelText(18, t.text).copyWith(shadows: outline),
              ),
            ),
          ],
        ),
      ),
    ];
    // Con letra grande, debajo del botón y a todo el ancho.
    final large = scaler.scale(10) > 13;
    Widget column(List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
    final below = ExcludeSemantics(child: column(details));
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: large ? title : column([title, below]),
          ),
        ),
        if (place != null) ...[
          if (!large) const SoundButton(),
          PixelButton(
            tr.search,
            semanticsLabel: tr.searchLabel,
            shadows: outline,
            onPressed: () {
              ref.read(homeProvider.notifier).pause();
              showSearchSheet(context);
            },
          ),
        ],
      ],
    );
    return KeyedSubtree(
      key: _headerKey,
      child: large
          ? column([
              row,
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: below),
                  if (place != null) const SoundButton(),
                ],
              ),
            ])
          : row,
    );
  }
}

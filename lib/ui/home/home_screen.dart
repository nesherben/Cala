import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../domain/sky_kind.dart';
import '../../scene/palettes.dart';
import '../../scene/pixel_scene.dart';
import '../../scene/scene_colors.dart';
import '../../scene/scene_params.dart';
import '../onboarding/onboarding_panel.dart';
import '../providers.dart';
import '../search/search_sheet.dart';
import '../widgets/scene_theme.dart';
import 'home_controller.dart';
import 'home_state.dart';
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

  final _colors = ValueNotifier(SceneColors(ScenePalette.day));
  final _headerKey = GlobalKey();
  final _scroll = ScrollController();
  late final AppLifecycleListener _lifecycle;
  double _headerBottom = 0;
  bool _sceneVisible = true, _scrolled = false, _hidden = false;

  /// Sin ciudad, la escena enseña lo que sabe hacer. Sin temperatura, para que
  /// no parezcan datos. Ordenadas para que las horas vayan casi seguidas.
  static const _demoScenes = [
    (19.0, SkyKind.partly, 45.0, 10.0),
    (22.0, SkyKind.clear, 5.0, 10.0),
    (23.0, SkyKind.snow, 90.0, 12.0),
    (8.0, SkyKind.clear, 5.0, 6.0),
    (13.0, SkyKind.partly, 45.0, 14.0),
    (16.0, SkyKind.storm, 95.0, 30.0),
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

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(homeProvider.notifier).resume(),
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
      final bottom = MediaQuery.paddingOf(context).top + 12 + box.size.height;
      if ((bottom - _headerBottom).abs() > .5) {
        setState(() => _headerBottom = bottom);
      }
    });
  }

  Future<void> _refresh() async {
    final home = ref.read(homeProvider.notifier)..pause();
    final message = await home.refresh();
    if (!mounted || message == null) return;
    final c = Tones(_colors.value);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          backgroundColor: c.text,
          shape: const RoundedRectangleBorder(),
          content: Text(message, style: pixelText(16, c.back)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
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
              body: Stack(
                children: [
                  RefreshIndicator(
                    color: t.back,
                    backgroundColor: t.text,
                    onRefresh: _refresh,
                    notificationPredicate: (n) =>
                        n.depth == 0 && state.place != null,
                    child: NotificationListener<ScrollUpdateNotification>(
                      onNotification: (n) {
                        if (n.depth == 0) {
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
                              child: _panel(context, state),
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
            );
          },
        ),
      ),
    );
  }

  Widget _panel(BuildContext context, HomeState state) {
    final view = state.view;
    if (view != null) return WeatherPanel(state: state, view: view);
    if (state.starting) return const SizedBox.shrink();
    if (state.place == null) return const OnboardingPanel();
    if (state.failure != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: PanelFooter(state: state),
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
    final (hour, sky, cloud, wind) = _demoScenes[_demoScene];
    return SceneParams(
      hour: hour,
      sky: sky,
      cloud: cloud,
      windKmh: wind,
      sunrise: 7.5,
      sunset: 19.5,
    );
  }

  Widget _scene(BuildContext context, HomeState state) {
    final t = SceneTheme.of(context);
    final view = state.view, place = state.place;
    final outline = pixelOutline(t.back);
    final subtitle = view != null
        ? view.skyLabel
        : place == null
        ? tr.tagline
        : state.failure != null
        ? tr.noData
        : tr.loading;
    final degrees = view?.point?.temp.round();
    return Stack(
      fit: StackFit.expand,
      children: [
        Semantics(
          image: true,
          label: tr.sceneLabel,
          child: TickerMode(
            enabled: _sceneVisible,
            child: PixelScene(
              params:
                  view?.scene ??
                  (!state.starting && place == null
                      ? _welcomeScene()
                      : _emptyScene()),
              temperatureTop: _headerBottom + 10,
              temperatureLeft: _margin,
              onPalette: (p) => _colors.value = SceneColors(p),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 12,
          left: _margin,
          right: 8,
          child: Row(
            key: _headerKey,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: MergeSemantics(
                  child: Semantics(
                    header: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          place?.name ?? 'Cala',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: pixelText(
                            27,
                            t.text,
                          ).copyWith(height: 1.1, shadows: outline),
                        ),
                        if (place?.spot != null)
                          Text(
                            tr.myLocation,
                            style: pixelText(
                              15,
                              t.text,
                            ).copyWith(shadows: outline),
                          ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          semanticsLabel: degrees == null
                              ? subtitle
                              : '${tr.degrees(degrees)}, $subtitle',
                          style: pixelText(
                            18,
                            t.text,
                          ).copyWith(shadows: outline),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (place != null)
                // El botón centra su texto en 48 dp: así queda a la altura del
                // nombre.
                Transform.translate(
                  offset: const Offset(0, -6),
                  child: PixelButton(
                    tr.search,
                    semanticsLabel: tr.searchLabel,
                    shadows: outline,
                    onPressed: () {
                      ref.read(homeProvider.notifier).pause();
                      showSearchSheet(context);
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../data/wallpaper.dart';
import '../../domain/landscape.dart';
import '../../domain/scene_mapping.dart';
import '../../domain/feast.dart';
import '../../domain/sky_kind.dart';
import '../../domain/wallpaper_spot.dart';
import '../../scene/bitmaps.dart';
import '../../scene/scene_params.dart';
import '../dates.dart';
import '../home/feast_controller.dart';
import '../home/home_controller.dart';
import '../home/landscape_controller.dart';
import '../moon/moon_picture.dart';
import '../providers.dart';
import '../rain/rain_alerts_controller.dart';
import '../units/units_controller.dart';
import '../widgets/motion.dart';
import '../widgets/pixel_options.dart';
import '../widgets/pixel_toggle.dart';
import '../widgets/scene_page.dart';
import '../widgets/edge_drag.dart';
import '../widgets/scene_theme.dart';
import '../widgets/sky_icon.dart';
import '../share/share_card.dart';
import 'paint_worker.dart';
import 'preparing.dart';
import 'wallpaper_image.dart';
import 'wallpaper_tour.dart';

/// Solo sale si el móvil deja cambiar el fondo.
class WallpaperButton extends ConsumerWidget {
  const WallpaperButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelTile(
    tr.wallpaper,
    icon: phoneBitmap,
    onPressed: () {
      ref.read(homeProvider.notifier).pause();
      openScenePage(context, const WallpaperScreen());
    },
  );
}

/// Lo que se puede elegir en el de a gusto. El que cambia solo es la escena de la aplicación.
enum _Part { hour, sky, land, people, season, moon, decor }

/// Lo que no se elige con la hora y el tiempo reales.
const _real = {_Part.hour, _Part.sky, _Part.moon};

/// Los adornos que se ofrecen: uno de cada clase, y no las cuarenta fiestas.
const _decors = [
  Feast.christmas,
  Feast.newYear,
  Feast.kings,
  Feast.lunarNewYear,
  Feast.valentine,
  Feast.carnival,
  Feast.hinamatsuri,
  Feast.easter,
  Feast.childrensDay,
  Feast.sanJuan,
  Feast.catDay,
  Feast.perseids,
  Feast.halloween,
  Feast.dayOfTheDead,
  Feast.loyKrathong,
  Feast.diwali,
];

/// La escena, de fondo de pantalla: la que cambia sola o una a gusto de cada cual. La vista
/// previa ocupa la pantalla entera; al tocarla se esconde el panel y se ve como quedará.
class WallpaperScreen extends ConsumerStatefulWidget {
  const WallpaperScreen({super.key});

  @override
  ConsumerState<WallpaperScreen> createState() => _WallpaperScreenState();
}

class _WallpaperScreenState extends ConsumerState<WallpaperScreen> {
  bool _busy = false;

  /// Se están preparando las imágenes del que cambia solo: tarda.
  bool _preparing = false;

  /// Sin panel, con un reloj y unos iconos de muestra.
  bool _whole = false;

  /// El que cambia solo o el fijo.
  bool _live = true;

  /// En movimiento o quieto, en los dos. Empieza como se dejó.
  bool _moving = false;

  /// Por dónde va el día de muestra del que cambia solo.
  final _stop = ValueNotifier<TourStop?>(null);
  _Part _part = _Part.hour;

  /// El de a gusto sigue la hora y el tiempo de verdad.
  bool _linked = false;

  /// Se está preguntando en qué pantalla va.
  bool _asking = false;

  /// Lo elegido para el fijo; con `null`, como en la portada.
  double? _hour;
  SkyKind? _sky;
  LandscapeChoice? _land;
  int? _people;
  Season? _season;
  double? _moon;

  /// Los adornos elegidos, o ninguno; con `null`, los de hoy.
  (Feast?,)? _decor;

  bool get _changed =>
      !_linked && (_hour != null || _sky != null || _moon != null) ||
      _land != null ||
      _people != null ||
      _season != null ||
      _decor != null;

  /// Qué ha pasado al ponerlo.
  String? _told;

  @override
  void initState() {
    super.initState();
    ref.read(wallpaperLookProvider).read().then((look) {
      if (!mounted) return;
      setState(() {
        _moving = look.moving;
        // El enlazado se abre como se dejó, para seguir cambiándolo.
        if (look.linked case final design?) {
          _live = false;
          _linked = true;
          _part = _Part.land;
          _land = design.land;
          _people = design.people;
          _season = design.season;
          _decor = design.decor;
        }
      });
    });
  }

  @override
  void dispose() {
    _stop.dispose();
    super.dispose();
  }

  Future<void> _do(Future<String?> Function() work) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _told = null;
    });
    String? text;
    try {
      text = await work();
    } catch (_) {
      text = tr.wallpaperFailed;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _told = text;
    });
  }

  /// Primero se preparan las imágenes a su medida: así la vista previa ya sale bien.
  Future<String?> _openLive([WallpaperDesign? design]) async {
    final wallpaper = ref.read(wallpaperProvider);
    final forecast = ref.read(homeProvider).forecast;
    setState(() => _preparing = true);
    try {
      await wallpaper.prepare();
      await ref.read(wallpaperLookProvider).write((
        moving: _moving,
        own: null,
        linked: design,
      ));
      if (forecast != null) {
        await ref
            .read(widgetPublisherProvider)
            .publish(
              forecast,
              ref.read(unitsProvider),
              festive: ref.read(festiveProvider),
              landscape: ref.read(landscapeChoiceProvider),
            );
      }
      // Si se ha vuelto atrás entretanto, ya no se quiere.
      if (!mounted) return null;
      return _result(await wallpaper.openLive());
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  /// Uno a gusto y en movimiento: lo dibuja Cala, y Android pregunta en qué pantalla.
  Future<String?> _openOwn(SceneParams scene, WallpaperInfo info) async {
    final png = await renderWallpaper(scene, info);
    await ref.read(wallpaperLookProvider).write((
      moving: true,
      own: scene,
      linked: null,
    ), png);
    if (!mounted) return null;
    return _result(await ref.read(wallpaperProvider).openLive());
  }

  String? _result(LiveResult r) => switch (r) {
    LiveResult.set => tr.wallpaperDone,
    LiveResult.asked => null,
    LiveResult.failed => tr.wallpaperByHand,
  };

  Future<String?> _set(
    SceneParams scene,
    WallpaperInfo info,
    WallpaperSpot spot,
  ) async {
    final png = await renderWallpaper(scene, info);
    return await ref.read(wallpaperProvider).set(png, spot)
        ? tr.wallpaperDone
        : tr.wallpaperFailed;
  }

  Future<String?> _share(SceneParams scene, WallpaperInfo info) async {
    await ref
        .read(imageSharerProvider)
        .share(await renderWallpaper(scene, info));
    return null;
  }

  /// La escena de la portada, con lo que se haya cambiado aquí.
  SceneParams _dream(SceneParams scene, [LandscapeChoice? other]) {
    final view = ref.watch(homeProvider.select((s) => s.view));
    final land = other ?? _land;
    final place = land == null || view == null
        ? scene.land
        : landscapeOf(view.forecast, land, view.day.date);
    return dreamScene(
      scene.bare,
      hour: _linked ? null : _hour,
      sky: _linked ? null : _sky,
      land: place.dressed(size: _people, season: _season),
      moon: _linked ? null : _moon,
      feast: _decor?.$1,
      festive: _decor == null,
    );
  }

  /// La luna solo se ve de noche y con el cielo abierto: al elegirla se ponen.
  void _pickMoon(SceneParams dream, int i) => _change(() {
    _moon = i / 8;
    if (dream.hour >= dream.sunrise - 1 && dream.hour <= dream.sunset + 1) {
      _hour = ((dream.sunset + 3) % 24).roundToDouble().clamp(0, 23);
    }
    if (dream.sky.index > SkyKind.partly.index) _sky = SkyKind.clear;
  });

  /// El paisaje número [i]; el del lugar cuenta como no haber cambiado nada.
  void _pick(SceneParams scene, int i) => _change(
    () => _land = _lands[i].kind == scene.land.kind ? null : _lands[i],
  );

  /// Cambiar algo borra lo que se dijera de la anterior.
  void _change(VoidCallback change) => setState(() {
    _told = null;
    change();
  });

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    final scene = ref.watch(sceneProvider);
    final info = ref.watch(wallpaperInfoProvider).value;
    if (scene == null || info == null) {
      return Scaffold(backgroundColor: t.back);
    }
    final worker = ref.watch(paintWorkerProvider);
    final live = _live && info.live;
    final dream = live ? scene.bare : _dream(scene);
    final at = _lands.indexWhere((l) => l.kind == dream.land.kind);
    final still = MediaQuery.disableAnimationsOf(context);
    final moving = live && !still;
    return PopScope(
      canPop: !_whole,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _whole = false);
      },
      child: Scaffold(
        backgroundColor: t.back,
        body: Preparing(
          scene,
          on: _preparing,
          child: LayoutBuilder(
            builder: (context, screen) => Column(
              children: [
                Expanded(
                  child: _Stage(
                    preview: moving
                        ? WallpaperTour(
                            worker,
                            dream,
                            info,
                            stop: _stop,
                            paused: _busy,
                          )
                        : live
                        ? _Preview(worker, dream, info)
                        : _Pager(
                            count: _lands.length,
                            index: at,
                            still: _busy,
                            page: (i) {
                              final page = _dream(scene, _lands[i]);
                              return i == at && _moving && info.live && !still
                                  ? WallpaperTour(
                                      worker,
                                      page,
                                      info,
                                      fixed: true,
                                      paused: _busy,
                                    )
                                  : _Preview(
                                      worker,
                                      page,
                                      info,
                                      beside: i != at,
                                    );
                            },
                            onChanged: (i) => _pick(scene, i),
                          ),
                    name: live ? null : tr.landscapeName(_lands[at]),
                    stop: moving ? _stop : null,
                    height: screen.maxHeight,
                    whole: _whole,
                    onTurn: () => setState(() => _whole = !_whole),
                    onReset: !live && _changed
                        ? () => _change(() {
                            _hour = _moon = null;
                            _sky = null;
                            _land = null;
                            _people = null;
                            _season = null;
                            _decor = null;
                          })
                        : null,
                  ),
                ),
                AnimatedSize(
                  duration: motion(context),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _whole
                      ? const SizedBox(width: double.infinity)
                      : ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: screen.maxHeight * .62,
                          ),
                          child: _panel(scene, dream, info, live),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel(
    SceneParams scene,
    SceneParams dream,
    WallpaperInfo info,
    bool live,
  ) {
    final t = SceneTheme.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: t.back,
        border: Border(top: BorderSide(color: t.soft, width: 2)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          18,
          12,
          18,
          12 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            if (info.live)
              PixelOptions(
                const [true, false],
                stretch: true,
                chosen: live,
                label: (v) => v ? tr.wallpaperLive : tr.wallpaperStill,
                onChoose: (v) => _change(() {
                  _live = v;
                  _asking = false;
                }),
              ),
            if (info.live && !_asking)
              PixelOptions(
                const [true, false],
                stretch: true,
                chosen: _moving,
                label: (v) => v ? tr.wallpaperMoving : tr.wallpaperQuiet,
                onChoose: (v) {
                  _change(() => _moving = v);
                  ref.read(batterySavingProvider.notifier).refresh();
                },
              ),
            if (live)
              Text(tr.wallpaperLiveText, style: pixelText(16, t.text))
            else if (_asking)
              ..._where(dream, info)
            else ...[
              if (info.live)
                PixelToggle(
                  tr.wallpaperLinked,
                  atEnd: true,
                  on: _linked,
                  onChanged: () => _change(() => _linked = !_linked),
                ),
              ..._choices(scene, dream),
            ],
            if (_moving && info.live && !_asking)
              if (ref.watch(batterySavingProvider)) ...[
                Text(
                  tr.wallpaperSaving,
                  style: pixelText(16, t.text, bold: true),
                ),
                PixelButton(
                  tr.openSaver,
                  framed: true,
                  onPressed: ref.read(batteryProvider).openSaver,
                ),
              ] else
                Text(tr.wallpaperMovingText, style: pixelText(16, t.soft)),
            if (_told case final s?)
              Semantics(
                liveRegion: true,
                child: Text(s, style: pixelText(16, t.text, bold: true)),
              ),
            if (live)
              PixelButton(
                _busy ? tr.wallpaperBusy : tr.wallpaperPreview,
                filled: true,
                onPressed: _busy ? null : () => _do(_openLive),
              )
            else if (!_asking)
              _actions(dream, info),
          ],
        ),
      ),
    );
  }

  /// Una cosa cada vez, para que el panel tape poco. Solo sale lo que ese paisaje distingue.
  List<Widget> _choices(SceneParams scene, SceneParams dream) {
    final worker = ref.watch(paintWorkerProvider);
    final sizes = sizesOf(dream.land.kind),
        seasons = seasonsOf(dream.land.kind);
    final parts = [
      for (final p in _Part.values)
        if (switch (p) {
          _Part.people => sizes.isNotEmpty,
          _Part.season => seasons.isNotEmpty,
          _ => !_linked || !_real.contains(p),
        })
          p,
    ];
    final part = parts.contains(_part) ? _part : _Part.land;
    // Primero el de hoy, si lo hay; después, ninguno.
    final today = scene.feast;
    final decors = <Feast?>[?today, null, ..._decors.where((f) => f != today)];
    return [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 8,
          children: [
            for (final p in parts)
              MergeSemantics(
                child: Semantics(
                  selected: p == part,
                  inMutuallyExclusiveGroup: true,
                  child: PixelButton(
                    switch (p) {
                      _Part.hour => tr.wallpaperHour,
                      _Part.sky => tr.wallpaperSky,
                      _Part.land => tr.landscape,
                      _Part.people => tr.wallpaperPeople,
                      _Part.season => tr.wallpaperSeason,
                      _Part.moon => tr.moon,
                      _Part.decor => tr.wallpaperDecor,
                    },
                    framed: true,
                    filled: p == part,
                    onPressed: () => setState(() => _part = p),
                  ),
                ),
              ),
          ],
        ),
      ),
      switch (part) {
        _Part.hour => _HourSlider(
          dream.hour,
          onChanged: (hour) => _change(() => _hour = hour),
        ),
        _Part.sky => _Strip(
          key: const ValueKey(_Part.sky),
          count: SkyKind.values.length,
          chosen: dream.sky.index,
          width: 78,
          height: 40,
          label: (i) => SkyKind.values[i].label,
          picture: (i) =>
              Center(child: SkyIcon(SkyKind.values[i], color: _ink, size: 27)),
          onChoose: (i) => _change(() => _sky = SkyKind.values[i]),
        ),
        _Part.land => _Strip(
          key: const ValueKey(_Part.land),
          count: _lands.length,
          chosen: _lands.indexWhere((l) => l.kind == dream.land.kind),
          width: 92,
          height: 72,
          label: (i) => tr.landscapeName(_lands[i]),
          picture: (i) => _Thumb(worker, _dream(scene, _lands[i])),
          onChoose: (i) => _pick(scene, i),
        ),
        _Part.people => _Strip(
          key: ValueKey((_Part.people, sizes.length)),
          count: sizes.length,
          chosen: sizes.indexOf(dream.land.size),
          width: 92,
          height: 72,
          label: (i) => tr.townSize(sizes[i]),
          picture: (i) => _Thumb(
            worker,
            dreamScene(dream, land: dream.land.dressed(size: sizes[i])),
          ),
          onChoose: (i) => _change(() => _people = sizes[i]),
        ),
        _Part.season => _Strip(
          key: ValueKey((_Part.season, seasons.length)),
          count: seasons.length,
          chosen: seasons.indexOf(dream.land.season),
          width: 92,
          height: 72,
          label: (i) => tr.seasonName(seasons[i]),
          picture: (i) => _Thumb(
            worker,
            dreamScene(dream, land: dream.land.dressed(season: seasons[i])),
          ),
          onChoose: (i) => _change(() => _season = seasons[i]),
        ),
        _Part.moon => _Strip(
          key: const ValueKey(_Part.moon),
          count: 8,
          chosen: ((dream.moonPhase ?? 0) * 8).round() % 8,
          width: 78,
          height: 40,
          label: tr.moonEighth,
          picture: (i) => Center(child: MoonPicture(i / 8, dot: 3)),
          onChoose: (i) => _pickMoon(dream, i),
        ),
        _Part.decor => _Strip(
          key: const ValueKey(_Part.decor),
          count: decors.length,
          chosen: decors.indexOf(dream.feast),
          width: 92,
          height: 72,
          label: (i) => switch (decors[i]) {
            null => tr.wallpaperPlain,
            final feast => tr.feastName(feast),
          },
          picture: (i) => _Thumb(
            worker,
            dreamScene(dream, feast: decors[i], festive: false),
          ),
          onChoose: (i) => _change(
            () => _decor = decors[i] == today && today != null
                ? null
                : (decors[i],),
          ),
        ),
      },
    ];
  }

  Color get _ink => SceneTheme.of(context).text;

  /// Inicio, bloqueo o los dos: elegir ya lo pone.
  List<Widget> _where(SceneParams dream, WallpaperInfo info) => [
    Text(tr.wallpaperWhere, style: pixelText(18, _ink, bold: true)),
    PixelRow([
      for (final spot in WallpaperSpot.values)
        PixelButton(
          tr.wallpaperSpot(spot),
          framed: true,
          onPressed: () {
            setState(() => _asking = false);
            _do(() => _set(dream, info, spot));
          },
        ),
      PixelButton(tr.cancel, onPressed: () => setState(() => _asking = false)),
    ]),
  ];

  Widget _actions(SceneParams dream, WallpaperInfo info) => PixelRow([
    PixelButton(
      _busy ? tr.wallpaperBusy : tr.wallpaperSet,
      filled: true,
      onPressed: _busy
          ? null
          : _linked
          ? () => _do(
              () => _openLive((
                land: _land,
                people: _people,
                season: _season,
                decor: _decor,
              )),
            )
          : _moving && info.live
          ? () => _do(() => _openOwn(dream, info))
          : () => _change(() => _asking = true),
    ),
    PixelButton(
      tr.wallpaperShare,
      framed: true,
      icon: shareBitmap,
      onPressed: _busy ? null : () => _do(() => _share(dream, info)),
    ),
  ]);
}

final _lands = LandscapeChoice.values.where((l) => l.kind != null).toList();

/// Los paisajes del fijo, uno al lado de otro: se pasa deslizando, y tras el último vuelve
/// el primero.
class _Pager extends StatefulWidget {
  const _Pager({
    required this.count,
    required this.index,
    required this.still,
    required this.page,
    required this.onChanged,
  });

  final int count, index;

  /// Mientras se prepara la imagen no se pasa a otra.
  final bool still;
  final Widget Function(int) page;
  final ValueChanged<int> onChanged;

  @override
  State<_Pager> createState() => _PagerState();
}

class _PagerState extends State<_Pager> {
  /// Se empieza lejos del cero, para poder ir hacia los dos lados.
  late int _page = widget.count * 1000 + widget.index;
  late final _pages = PageController(initialPage: _page);

  @override
  void didUpdateWidget(_Pager old) {
    super.didUpdateWidget(old);
    // Elegido en el panel, no deslizando.
    if (widget.index == _page % widget.count) return;
    _page += widget.index - _page % widget.count;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _pages.jumpToPage(_page);
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageView.builder(
    controller: _pages,
    // Los de al lado, ya dibujados.
    allowImplicitScrolling: true,
    physics: widget.still ? const NeverScrollableScrollPhysics() : null,
    onPageChanged: (page) {
      if (page == _page) return;
      _page = page;
      widget.onChanged(page % widget.count);
    },
    itemBuilder: (_, i) => widget.page(i % widget.count),
  );
}

/// El fondo a tamaño real. Con el panel abierto se sube, para que Cala no quede detrás.
class _Stage extends StatelessWidget {
  const _Stage({
    required this.preview,
    required this.height,
    required this.whole,
    required this.onTurn,
    this.stop,
    this.name,
    this.onReset,
  });

  final Widget preview;

  /// El paisaje que se ve, si se puede pasar a otro.
  final String? name;

  /// El alto de la pantalla entera.
  final double height;
  final bool whole;
  final VoidCallback onTurn;

  /// La hora y el tiempo que se ven, si va cambiando.
  final ValueNotifier<TourStop?>? stop;

  /// Si se ha cambiado algo, para volver a la escena de la portada.
  final VoidCallback? onReset;

  /// Hasta dónde llega la escena; debajo solo hay suelo.
  static const _ground = .8;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final over = height - box.maxHeight;
      final top = (height * _ground - box.maxHeight).clamp(0.0, over);
      return Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            button: true,
            label: whole ? tr.wallpaperPanel : tr.wallpaperWhole,
            onTap: onTurn,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTurn,
              child: ClipRect(
                child: OverflowBox(
                  minHeight: height,
                  maxHeight: height,
                  alignment: Alignment(0, over < 1 ? 0 : top / over * 2 - 1),
                  child: preview,
                ),
              ),
            ),
          ),
          if (whole)
            IgnorePointer(child: ExcludeSemantics(child: _Phone(stop, name)))
          else ...[
            if (stop case final stop?)
              Positioned(left: 18, bottom: 10, child: _StopLabel(stop)),
            if (name case final name?)
              Positioned(
                left: 18,
                right: 18,
                bottom: 10,
                child: Wrap(
                  alignment: onReset == null
                      ? WrapAlignment.end
                      : WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (onReset case final reset?)
                      PixelButton(
                        tr.wallpaperNow,
                        filled: true,
                        onPressed: reset,
                      ),
                    // El lector de pantalla ya lo dice en la fila de paisajes.
                    IgnorePointer(child: ExcludeSemantics(child: _Sign(name))),
                  ],
                ),
              ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 8,
              left: 18,
              right: 18,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 8,
                children: [
                  PixelButton(
                    tr.back,
                    filled: true,
                    onPressed: () => Navigator.pop(context),
                  ),
                  PixelButton(
                    tr.wallpaperWhole,
                    filled: true,
                    icon: phoneBitmap,
                    onPressed: onTurn,
                  ),
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

/// Un rótulo corto sobre el dibujo.
class _Sign extends StatelessWidget {
  const _Sign(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return Container(
      color: t.back,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: pixelText(16, t.text),
      ),
    );
  }
}

/// Qué hora y qué tiempo se ven. Cambia mucho: el lector de pantalla no lo dice.
class _StopLabel extends StatelessWidget {
  const _StopLabel(this.stop);

  final ValueNotifier<TourStop?> stop;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: ValueListenableBuilder(
          valueListenable: stop,
          builder: (_, at, _) => at == null
              ? const SizedBox()
              : Container(
                  color: t.back,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      PixelIcon(
                        at.night && at.sky == SkyKind.clear
                            ? moonBitmap
                            : skyBitmaps[at.sky]!,
                        color: t.text,
                        size: 18,
                      ),
                      Text(
                        '${two(at.hour)}:00  ${at.sky.label}',
                        style: pixelText(16, t.text),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

/// Lo que el móvil pone encima: el reloj arriba y, abajo, los iconos fijos y el buscador.
class _Phone extends ConsumerStatefulWidget {
  const _Phone(this.stop, this.name);

  final ValueNotifier<TourStop?>? stop;
  final String? name;

  @override
  ConsumerState<_Phone> createState() => _PhoneState();
}

class _PhoneState extends ConsumerState<_Phone> {
  /// El paisaje con el que se abrió: el nombre sale al pasar a otro.
  late final _first = widget.name;
  bool _swiped = false;

  @override
  void didUpdateWidget(_Phone old) {
    super.didUpdateWidget(old);
    _swiped = _swiped || widget.name != _first;
  }

  @override
  Widget build(BuildContext context) {
    final stop = widget.stop, name = widget.name;
    final t = SceneTheme.of(context), size = MediaQuery.sizeOf(context);
    final now = ref.watch(clockProvider)().toLocal();
    final outline = pixelOutline(t.back);
    final glass = t.soft.withValues(alpha: .55);
    return Stack(
      children: [
        Positioned(
          top: size.height * .11,
          left: 0,
          right: 0,
          child: ListenableBuilder(
            listenable: Listenable.merge([stop]),
            builder: (_, _) => Text(
              switch (stop?.value) {
                final at? => '${two(at.hour)}:00',
                null => clock(now),
              },
              textAlign: TextAlign.center,
              textScaler: TextScaler.noScaling,
              style: pixelText(64, t.text).copyWith(shadows: outline),
            ),
          ),
        ),
        Positioned(
          left: 28,
          right: 28,
          bottom: 28 + MediaQuery.paddingOf(context).bottom,
          child: Column(
            spacing: 18,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 4; i++)
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: glass,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                ],
              ),
              Container(
                height: 42,
                decoration: BoxDecoration(
                  color: glass,
                  borderRadius: BorderRadius.circular(21),
                ),
              ),
            ],
          ),
        ),
        // Se va sola, para no estorbar.
        Center(
          child: TweenAnimationBuilder<double>(
            key: ValueKey(_swiped ? name : null),
            tween: Tween(begin: 1, end: 0),
            duration: const Duration(seconds: 3),
            curve: const Interval(.8, 1),
            builder: (_, a, child) => Opacity(opacity: a, child: child),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_swiped)
                  _Sign(name!)
                else ...[
                  _Sign(tr.wallpaperPanel),
                  if (name != null) _Sign(tr.wallpaperSwipe),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Fila de dibujos que se desliza, con el elegido a la vista. Los nombres van en una línea:
/// las casillas son todas iguales, a la medida del más largo.
class _Strip extends StatefulWidget {
  const _Strip({
    super.key,
    required this.count,
    required this.chosen,
    required this.width,
    required this.height,
    required this.label,
    required this.picture,
    required this.onChoose,
  });

  final int count, chosen;
  final double width, height;
  final String Function(int) label;
  final Widget Function(int) picture;
  final ValueChanged<int> onChoose;

  @override
  State<_Strip> createState() => _StripState();
}

class _StripState extends State<_Strip> {
  ScrollController? _scroll;
  double _scale = 1, _wide = 0;

  /// Donde empieza la casilla [i].
  double _left(int i) => i * (_wide + 8);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final style = pixelText(14, Colors.white);
    _wide = [
      for (var i = 0; i < widget.count; i++)
        lineWidth(context, widget.label(i), style) + 18,
    ].fold(widget.width, math.max);
    // Al abrir, con el anterior al elegido a la izquierda.
    _scroll ??= ScrollController(
      initialScrollOffset: _left(math.max(0, widget.chosen - 1)),
    );
  }

  /// Si el elegido cambia desde fuera, la fila lo sigue.
  @override
  void didUpdateWidget(_Strip old) {
    super.didUpdateWidget(old);
    if (old.chosen == widget.chosen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll!.hasClients) return;
      final at = _scroll!.position;
      final left = _left(widget.chosen), right = left + _wide;
      final to = left < at.pixels
          ? left
          : right > at.pixels + at.viewportDimension
          ? right - at.viewportDimension
          : at.pixels;
      if (to == at.pixels) return;
      final time = motion(context);
      if (time == Duration.zero) return at.jumpTo(to);
      at.animateTo(to, duration: time, curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return SizedBox(
      height: widget.height + 12 + 22 * _scale,
      child: ListView.separated(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        itemCount: widget.count,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final on = i == widget.chosen;
          void choose() => widget.onChoose(i);
          return Semantics(
            button: true,
            selected: on,
            inMutuallyExclusiveGroup: true,
            label: widget.label(i),
            onTap: choose,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: choose,
              child: Container(
                width: _wide,
                color: on ? t.text : t.dim,
                padding: const EdgeInsets.all(3),
                child: Column(
                  children: [
                    SizedBox(
                      height: widget.height,
                      width: double.infinity,
                      child: ColoredBox(
                        color: t.back,
                        child: widget.picture(i),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          widget.label(i),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          softWrap: false,
                          style: pixelText(
                            14,
                            on ? t.back : t.text,
                          ).copyWith(height: 1.05),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HourSlider extends StatelessWidget {
  const _HourSlider(this.hour, {required this.onChanged});

  final double hour;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    String clock(double h) => '${two(h.round())}:00';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: '${tr.wallpaperHour}  ',
            style: pixelText(15, t.soft),
            children: [
              TextSpan(
                text: clock(hour),
                style: pixelText(18, t.text, bold: true),
              ),
            ],
          ),
        ),
        EdgeDrag(
          onDrag: (part) => onChanged((part * 23).roundToDouble()),
          child: Slider(
            value: hour.clamp(0, 23),
            max: 23,
            divisions: 23,
            // Sin el margen de fábrica: alineada con lo demás.
            padding: const EdgeInsets.symmetric(vertical: 14),
            activeColor: t.text,
            inactiveColor: t.mid,
            semanticFormatterCallback: clock,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

/// Una imagen que se repinta al cambiar la escena.
abstract class _Painted extends StatefulWidget {
  const _Painted(this.worker, this.scene, {this.beside = false});

  final PaintWorker worker;
  final SceneParams scene;

  /// Al lado del que se ve: puede esperar a que se deje de tocar.
  final bool beside;

  Future<ui.Image> paint();
  FilterQuality get quality;

  @override
  State<_Painted> createState() => _PaintedState();
}

/// Cómo quedará, a pantalla completa.
class _Preview extends _Painted {
  const _Preview(super.worker, super.scene, this.info, {super.beside});

  final WallpaperInfo info;

  @override
  Future<ui.Image> paint() async =>
      paintedImage(await worker.still(scene, info));

  @override
  FilterQuality get quality => FilterQuality.none;
}

/// Un paisaje en pequeño, con la hora y el tiempo elegidos.
class _Thumb extends _Painted {
  const _Thumb(super.worker, super.scene);

  @override
  Future<ui.Image> paint() async {
    final p = await worker.small(scene, 86, 72);
    return pixelImage(p.pixels, p.width, p.height);
  }

  @override
  FilterQuality get quality => FilterQuality.medium;
}

class _PaintedState extends State<_Painted> {
  ui.Image? _image;
  Timer? _rest;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _paint();
  }

  @override
  void didUpdateWidget(_Painted old) {
    super.didUpdateWidget(old);
    if (old.scene == widget.scene) return;
    _rest?.cancel();
    if (widget.beside) {
      _rest = Timer(const Duration(milliseconds: 200), _paint);
    } else {
      _paint();
    }
  }

  /// De uno en uno: si entretanto ha cambiado, se enseña este y se va a por el último. Así
  /// la vista previa sigue al dedo aunque el móvil no llegue a dibujarlos todos.
  Future<void> _paint() async {
    if (_busy) return;
    _busy = true;
    final scene = widget.scene;
    final image = await widget.paint();
    _busy = false;
    if (!mounted) return image.dispose();
    setState(() {
      _image?.dispose();
      _image = image;
    });
    if (scene != widget.scene && !(_rest?.isActive ?? false)) await _paint();
  }

  @override
  void dispose() {
    _rest?.cancel();
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RawImage(
    image: _image,
    fit: BoxFit.cover,
    width: double.infinity,
    filterQuality: widget.quality,
  );
}

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../data/wallpaper.dart';
import '../../domain/landscape.dart';
import '../../domain/scene_mapping.dart';
import '../../domain/sky_kind.dart';
import '../../domain/wallpaper_spot.dart';
import '../../scene/bitmaps.dart';
import '../../scene/scene_params.dart';
import '../dates.dart';
import '../home/feast_controller.dart';
import '../home/home_controller.dart';
import '../home/landscape_controller.dart';
import '../providers.dart';
import '../units/units_controller.dart';
import '../widgets/pixel_card.dart';
import '../widgets/pixel_options.dart';
import '../widgets/pixel_toggle.dart';
import '../widgets/pixel_turn.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';
import 'wallpaper_image.dart';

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

/// La escena, de fondo de pantalla: la que cambia sola o una a gusto de cada cual.
class WallpaperScreen extends ConsumerStatefulWidget {
  const WallpaperScreen({super.key});

  @override
  ConsumerState<WallpaperScreen> createState() => _WallpaperScreenState();
}

class _WallpaperScreenState extends ConsumerState<WallpaperScreen> {
  WallpaperSpot _spot = WallpaperSpot.both;
  bool _busy = false;

  /// Lo elegido para el fijo; con `null`, como en la portada.
  double? _hour;
  SkyKind? _sky;
  LandscapeChoice? _land;
  bool _feast = true;

  /// Qué ha pasado, y con cuál de las dos.
  ({bool live, String text})? _told;

  Future<void> _do(bool live, Future<String?> Function() work) async {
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
      _told = text == null ? null : (live: live, text: text);
    });
  }

  /// Primero se preparan las imágenes a su medida: así la vista previa ya sale bien.
  Future<String?> _live() async {
    final wallpaper = ref.read(wallpaperProvider);
    final forecast = ref.read(homeProvider).forecast;
    await wallpaper.prepare();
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
    return await wallpaper.openLive() ? null : tr.wallpaperByHand;
  }

  Future<String?> _set(SceneParams scene, WallpaperInfo info) async {
    final png = await renderWallpaper(scene, info);
    return await ref.read(wallpaperProvider).set(png, _spot)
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
  SceneParams _dream(SceneParams scene) {
    final view = ref.watch(homeProvider.select((s) => s.view));
    final land = _land;
    return dreamScene(
      scene.bare,
      hour: _hour,
      sky: _sky,
      land: land == null || view == null
          ? null
          : landscapeOf(view.forecast, land, view.day.date),
      festive: _feast,
    );
  }

  /// Cambiar algo borra lo que se dijera de la anterior.
  void _change(VoidCallback change) => setState(() {
    _told = null;
    change();
  });

  Widget _tell(bool live) => _told?.live == live
      ? Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Semantics(liveRegion: true, child: PageText(_told!.text)),
        )
      : const SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    final scene = ref.watch(sceneProvider);
    final info = ref.watch(wallpaperInfoProvider).value;
    final dream = scene == null ? null : _dream(scene);
    final changed = _hour != null || _sky != null || _land != null || !_feast;
    return ScenePage(
      title: tr.wallpaper,
      scene: scene,
      children: [
        PageText(tr.wallpaperIntro),
        const SizedBox(height: 4),
        if (scene != null && dream != null && info != null) ...[
          if (info.live)
            PixelCard(
              icon: clockBitmap,
              title: tr.wallpaperLive,
              text: tr.wallpaperLiveText,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PixelButton(
                    _busy ? tr.wallpaperBusy : tr.wallpaperPreview,
                    framed: true,
                    onPressed: _busy ? null : () => _do(true, _live),
                  ),
                  _tell(true),
                ],
              ),
            ),
          PixelCard(
            icon: phoneBitmap,
            title: tr.wallpaperStill,
            text: tr.wallpaperStillText,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                _Chooser(
                  preview: _Preview(dream, info),
                  steps: [
                    _Step(
                      tr.wallpaperSky,
                      SkyKind.values,
                      chosen: dream.sky,
                      label: (sky) => sky.label,
                      onChoose: (sky) => _change(() => _sky = sky),
                    ),
                    _Step(
                      tr.landscape,
                      _lands,
                      chosen: _lands.firstWhere(
                        (l) => l.kind == dream.land.kind,
                      ),
                      label: tr.landscapeName,
                      onChoose: (land) => _change(() => _land = land),
                    ),
                    if (changed)
                      PixelButton(
                        tr.wallpaperNow,
                        onPressed: () => _change(() {
                          _hour = _sky = _land = null;
                          _feast = true;
                        }),
                      ),
                  ],
                ),
                _HourSlider(
                  dream.hour,
                  onChanged: (hour) => _change(() => _hour = hour),
                ),
                if (scene.feast != null)
                  PixelToggle(
                    tr.wallpaperFeast,
                    on: _feast,
                    onChanged: () => _change(() => _feast = !_feast),
                  ),
                PixelOptions(
                  WallpaperSpot.values,
                  chosen: _spot,
                  label: tr.wallpaperSpot,
                  onChoose: (spot) => setState(() => _spot = spot),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    PixelButton(
                      tr.wallpaperSet,
                      framed: true,
                      onPressed: _busy
                          ? null
                          : () => _do(false, () => _set(dream, info)),
                    ),
                    PixelButton(
                      tr.wallpaperShare,
                      framed: true,
                      icon: shareBitmap,
                      onPressed: _busy
                          ? null
                          : () => _do(false, () => _share(dream, info)),
                    ),
                  ],
                ),
                _tell(false),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

final _lands = LandscapeChoice.values.where((l) => l.kind != null).toList();

/// La vista previa y, al lado, lo que se cambia sin perderla de vista.
class _Chooser extends StatelessWidget {
  const _Chooser({required this.preview, required this.steps});

  final Widget preview;
  final List<Widget> steps;

  @override
  Widget build(BuildContext context) {
    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: steps,
    );
    return MediaQuery.textScalerOf(context).scale(10) > 13
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [preview, side],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              preview,
              Expanded(child: side),
            ],
          );
  }
}

/// Uno de varios, pasando de uno en uno y dando la vuelta.
class _Step<T> extends StatelessWidget {
  const _Step(
    this.title,
    this.values, {
    required this.chosen,
    required this.label,
    required this.onChoose,
  });

  final String title;
  final List<T> values;
  final T chosen;
  final String Function(T) label;
  final ValueChanged<T> onChoose;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    void turn(int step) =>
        onChoose(values[(values.indexOf(chosen) + step) % values.length]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: pixelText(15, t.soft)),
        Semantics(
          liveRegion: true,
          child: Text(label(chosen), style: pixelText(18, t.text, bold: true)),
        ),
        Row(
          children: [
            for (final step in const [-1, 1])
              PixelTurn(
                '$title: ${step < 0 ? tr.previous : tr.next}',
                quarters: step < 0 ? 1 : 3,
                onPressed: () => turn(step),
              ),
          ],
        ),
      ],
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
        Slider(
          value: hour.clamp(0, 23),
          max: 23,
          divisions: 23,
          activeColor: t.text,
          inactiveColor: t.mid,
          semanticFormatterCallback: clock,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// Cómo quedará, con la forma de la pantalla del móvil.
class _Preview extends StatefulWidget {
  const _Preview(this.scene, this.info);

  final SceneParams scene;
  final WallpaperInfo info;

  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    _paint();
  }

  @override
  void didUpdateWidget(_Preview old) {
    super.didUpdateWidget(old);
    if (old.scene != widget.scene || old.info != widget.info) _paint();
  }

  Future<void> _paint() async {
    final scene = widget.scene;
    final image = await paintWallpaper(scene, widget.info);
    if (!mounted || scene != widget.scene) return image.dispose();
    setState(() {
      _image?.dispose();
      _image = image;
    });
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      height: 260,
      decoration: BoxDecoration(
        border: Border.all(color: SceneTheme.of(context).soft, width: 2),
      ),
      child: AspectRatio(
        aspectRatio: widget.info.width / widget.info.height,
        child: RawImage(
          image: _image,
          fit: BoxFit.cover,
          // Más pequeña que la de verdad: sin suavizar, la trama hace aguas.
          filterQuality: FilterQuality.medium,
        ),
      ),
    ),
  );
}

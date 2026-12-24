import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/units.dart';
import '../../domain/diary.dart';
import '../../scene/bitmaps.dart';
import '../home/feast_controller.dart';
import '../home/home_controller.dart';
import '../providers.dart';
import '../units/units_controller.dart';
import '../widgets/sky_icon.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';
import 'diary_images.dart';

class DiaryButton extends ConsumerWidget {
  const DiaryButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelButton(
    tr.diaryTile,
    framed: true,
    icon: diaryBitmap,
    onPressed: () {
      ref.read(homeProvider.notifier).pause();
      openScenePage(context, const DiaryScreen());
    },
  );
}

/// Un mes en miniaturas; el día elegido, arriba en grande.
class DiaryScreen extends ConsumerStatefulWidget {
  const DiaryScreen({super.key});

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen> {
  /// `null` mientras se lee.
  List<DiaryDay>? _all;
  List<DiaryDay> _days = const [];
  List<ui.Image> _images = const [];
  DateTime? _month;
  DiaryDay? _chosen;
  bool _sure = false, _busy = false, _failed = false;

  /// Si se cambia de mes a media carga, manda el último.
  int _turn = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _forget(_images);
    super.dispose();
  }

  static void _forget(List<ui.Image> images) {
    for (final image in images) {
      image.dispose();
    }
  }

  Future<void> _load() async {
    final all = await ref.read(diaryStoreProvider).read();
    if (!mounted) return;
    _all = all;
    if (all.isEmpty) {
      setState(() {});
    } else {
      await _open(all.last.date, chosen: all.last);
    }
  }

  Future<void> _open(DateTime date, {DiaryDay? chosen}) async {
    final turn = ++_turn;
    final month = DateTime.utc(date.year, date.month);
    final days = [
      for (final d in _all!)
        if (d.date.year == month.year && d.date.month == month.month) d,
    ];
    final images = await diaryImages(days, festive: ref.read(festiveProvider));
    if (!mounted || turn != _turn) {
      _forget(images);
      return;
    }
    final old = _images;
    setState(() {
      _month = month;
      _days = days;
      _images = images;
      _chosen = chosen ?? days.lastOrNull;
      _sure = false;
    });
    // Aún se pueden estar pintando en este fotograma.
    WidgetsBinding.instance.addPostFrameCallback((_) => _forget(old));
  }

  bool _has(int step) {
    final month = _month, all = _all;
    if (month == null || all == null || all.isEmpty) return false;
    return step < 0
        ? all.first.date.isBefore(month)
        : !all.last.date.isBefore(DateTime.utc(month.year, month.month + 1));
  }

  Future<void> _share(Tones colors) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await ref
          .read(imageSharerProvider)
          .share(await renderMonthCard(_month!, _days, _images, colors));
    } catch (_) {
      _failed = true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clear() async {
    if (!_sure) {
      setState(() => _sure = true);
      return;
    }
    await ref.read(diaryStoreProvider).clear();
    if (!mounted) return;
    final old = _images;
    _turn++;
    setState(() {
      _all = const [];
      _days = const [];
      _images = const [];
      _month = null;
      _chosen = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _forget(old));
  }

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    final units = ref.watch(unitsProvider);
    final festive = ref.watch(festiveProvider);
    final chosen = _chosen, month = _month;
    return ScenePage(
      title: tr.diary,
      scene: chosen?.scene(festive: festive) ?? ref.watch(sceneProvider),
      children: [
        if (month != null && chosen != null) ...[
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Text(
                _tell(chosen, units, festive),
                style: pixelText(17, t.text),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  tr.month(month),
                  style: pixelText(20, t.text, bold: true),
                ),
              ),
              _Turn(
                tr.monthBefore,
                quarters: 1,
                onPressed: _has(-1)
                    ? () => _open(DateTime.utc(month.year, month.month - 1))
                    : null,
              ),
              _Turn(
                tr.monthAfter,
                quarters: 3,
                onPressed: _has(1)
                    ? () => _open(DateTime.utc(month.year, month.month + 1))
                    : null,
              ),
            ],
          ),
          _Grid(
            month: month,
            days: _days,
            images: _images,
            chosen: chosen,
            tell: (d) => _tell(d, units, festive),
            onChosen: (d) => setState(() => _chosen = d),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PixelButton(
                tr.diaryShare,
                framed: true,
                icon: shareBitmap,
                onPressed: _busy ? null : () => _share(t),
              ),
              PixelButton(
                _sure ? tr.diaryClearSure : tr.diaryClear,
                onPressed: _clear,
              ),
            ],
          ),
          if (_failed) PageText(tr.cannotShare),
        ] else if (_all != null)
          PageText(tr.diaryEmpty)
        else
          PageText(tr.loading),
        const SizedBox(height: 8),
        PageText(tr.diaryNote),
      ],
    );
  }

  /// «Martes 22 de diciembre. Lluvia, 12° / 5°. Navidad.»
  String _tell(DiaryDay d, Units units, bool festive) => [
    tr.longDate(d.date),
    '${d.sky.label}, ${units.degrees(d.max)}° / ${units.degrees(d.min)}°',
    if (festive && d.feast != null) tr.feastName(d.feast!.feast),
  ].join('. ');
}

class _Turn extends StatelessWidget {
  const _Turn(this.label, {required this.quarters, required this.onPressed});

  final String label;
  final int quarters;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        child: RotatedBox(
          quarterTurns: quarters,
          child: PixelIcon(
            downBitmap,
            color: onPressed == null ? t.dim : t.text,
            size: 18,
          ),
        ),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.month,
    required this.days,
    required this.images,
    required this.chosen,
    required this.tell,
    required this.onChosen,
  });

  final DateTime month;
  final List<DiaryDay> days;
  final List<ui.Image> images;
  final DiaryDay chosen;
  final String Function(DiaryDay) tell;
  final void Function(DiaryDay) onChosen;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context), first = firstCell(month);
    final count = daysIn(month), rows = ((first + count) / 7).ceil();
    // La letra de las casillas no crece: es solo el número.
    Widget cell(int at) {
      final n = at - first + 1;
      if (n < 1 || n > count) return const SizedBox();
      final i = days.indexWhere((d) => d.date.day == n);
      if (i < 0) {
        return Container(
          alignment: Alignment.center,
          color: t.dim,
          child: ExcludeSemantics(
            child: Text(
              '$n',
              textScaler: TextScaler.noScaling,
              style: pixelText(14, t.soft),
            ),
          ),
        );
      }
      final day = days[i], on = identical(day, chosen);
      return Semantics(
        button: true,
        selected: on,
        label: tell(day),
        onTap: () => onChosen(day),
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => onChosen(day),
          child: Container(
            foregroundDecoration: on
                ? BoxDecoration(border: Border.all(color: t.text, width: 3))
                : null,
            child: RawImage(
              image: images[i],
              fit: BoxFit.fill,
              filterQuality: FilterQuality.none,
            ),
          ),
        ),
      );
    }

    return Column(
      spacing: 3,
      children: [
        for (var r = 0; r < rows; r++)
          Row(
            spacing: 3,
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: AspectRatio(aspectRatio: 1, child: cell(r * 7 + c)),
                ),
            ],
          ),
      ],
    );
  }
}

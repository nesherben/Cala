import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/units.dart';
import '../../domain/diary.dart';
import '../../domain/landscape.dart';
import '../../scene/bitmaps.dart';
import '../backup/backup_controller.dart';
import '../backup/backup_screen.dart';
import '../dates.dart';
import '../home/feast_controller.dart';
import '../home/home_controller.dart';
import '../providers.dart';
import '../units/units_controller.dart';
import '../widgets/pixel_options.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';
import '../widgets/sky_icon.dart';
import 'diary_card.dart';
import 'diary_controller.dart';
import 'diary_tile.dart';

class DiaryButton extends ConsumerWidget {
  const DiaryButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.read(diaryProvider.notifier).today;
    final mood = ref
        .watch(diaryProvider)
        ?.where((d) => d.date == today)
        .firstOrNull
        ?.mood;
    return PixelButton(
      mood == null ? tr.diaryAsk : tr.diaryToday(tr.mood(mood)),
      framed: true,
      icon: mood == null ? diaryBitmap : moodBitmaps[mood],
      onPressed: () {
        ref.read(homeProvider.notifier).pause();
        openScenePage(context, const DiaryScreen());
      },
    );
  }
}

/// Cómo se está hoy y, debajo, el mes o el año en píxeles.
class DiaryScreen extends ConsumerStatefulWidget {
  const DiaryScreen({super.key});

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen> {
  final _note = TextEditingController();
  late DateTime _chosen = ref.read(diaryProvider.notifier).today;
  late DateTime _month = DateTime.utc(_chosen.year, _chosen.month);

  /// El día al que pertenece lo que hay escrito en [_note].
  DateTime? _noteDay;
  Timer? _saving;
  bool _year = false, _sure = false, _busy = false;
  String? _problem;

  late final DiaryController _diary = ref.read(diaryProvider.notifier);

  @override
  void dispose() {
    _saveNote();
    _note.dispose();
    super.dispose();
  }

  Future<void> _mark(Mood mood) async {
    _saveNote();
    final today = _diary.today;
    setState(() {
      _chosen = today;
      _month = DateTime.utc(today.year, today.month);
      _sure = false;
    });
    final saved = await _diary.mark(mood);
    if (mounted) setState(() => _problem = saved ? null : tr.diaryNotSaved);
  }

  /// Al dejar de escribir, sin guardar letra a letra.
  void _typed(String _) {
    _saving?.cancel();
    _saving = Timer(const Duration(milliseconds: 600), _saveNote);
  }

  void _saveNote() {
    _saving?.cancel();
    _saving = null;
    final day = _noteDay;
    if (day == null) return;
    unawaited(
      _diary.write(day, _note.text).then((saved) {
        if (mounted && !saved) setState(() => _problem = tr.diaryNotSaved);
      }),
    );
  }

  void _turn(int step) => setState(() {
    _month = DateTime.utc(
      _month.year + (_year ? step : 0),
      _month.month + (_year ? 0 : step),
    );
    _sure = false;
  });

  /// Del primer mes apuntado al actual: antes no hay nada, y después tampoco.
  bool _has(int step, List<DiaryDay> days) {
    final today = _diary.today;
    final first = days.isEmpty ? today : days.first.date;
    if (_year) {
      return step < 0 ? first.year < _month.year : today.year > _month.year;
    }
    return step < 0
        ? first.isBefore(_month)
        : !today.isBefore(DateTime.utc(_month.year, _month.month + 1));
  }

  Future<void> _share(List<DiaryDay> days, Tones colors) async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await ref
          .read(imageSharerProvider)
          .share(
            await renderDiaryCard(
              _month,
              days,
              colors,
              year: _year,
              today: _diary.today,
            ),
          );
    } catch (_) {
      _problem = tr.cannotShare;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clear() async {
    if (!_sure) {
      setState(() => _sure = true);
      return;
    }
    _saving?.cancel();
    _noteDay = null;
    _note.clear();
    final done = await _diary.clear();
    if (!mounted) return;
    setState(() {
      _sure = false;
      _problem = done ? null : tr.diaryNotSaved;
      _chosen = _diary.today;
      _month = DateTime.utc(_chosen.year, _chosen.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    final units = ref.watch(unitsProvider), days = ref.watch(diaryProvider);
    final byDate = {for (final d in days ?? const <DiaryDay>[]) d.date: d};
    final today = _diary.today, now = byDate[today], chosen = byDate[_chosen];
    if (now != null && _noteDay != today) {
      _noteDay = today;
      _note.text = now.note;
    }
    // Hoy, la misma escena que en la portada; otro día, su tiempo en el mismo paisaje.
    final live = ref.watch(sceneProvider);
    final past = _chosen == today && live != null
        ? null
        : chosen?.weather?.sceneIn(live?.land ?? Landscape.cove);
    return ScenePage(
      title: tr.diary,
      scene: past ?? live,
      children: [
        PageTitle(tr.howAreYou),
        _Moods(chosen: now?.mood, onChoose: days == null ? null : _mark),
        if (now != null) ...[
          const SizedBox(height: 10),
          _NoteField(
            controller: _note,
            onChanged: _typed,
            onDone: (_) => _saveNote(),
          ),
        ],
        if (_problem case final s?)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: PageText(s),
            ),
          ),
        const SizedBox(height: 14),
        PixelOptions(
          const [false, true],
          chosen: _year,
          label: (year) => year ? tr.year : tr.monthWord,
          onChoose: (year) => setState(() => _year = year),
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                _year ? '${_month.year}' : tr.month(_month),
                style: pixelText(20, t.text, bold: true),
              ),
            ),
            for (final step in const [-1, 1])
              _Turn(
                _year
                    ? (step < 0 ? tr.yearBefore : tr.yearAfter)
                    : (step < 0 ? tr.monthBefore : tr.monthAfter),
                quarters: step < 0 ? 1 : 3,
                onPressed: _has(step, days ?? const [])
                    ? () => _turn(step)
                    : null,
              ),
          ],
        ),
        if (_year)
          _YearGrid(
            year: _month.year,
            today: today,
            byDate: byDate,
            onMonth: (m) => setState(() {
              _month = m;
              _year = false;
            }),
          )
        else ...[
          _MonthGrid(
            month: _month,
            byDate: byDate,
            today: today,
            chosen: _chosen,
            tell: (d) => _tell(d, units),
            onChosen: (d) => setState(() => _chosen = d),
          ),
          if (chosen != null &&
              chosen.date.year == _month.year &&
              chosen.date.month == _month.month)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(_tell(chosen, units), style: pixelText(17, t.text)),
              ),
            ),
        ],
        const SizedBox(height: 12),
        if (byDate.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PixelButton(
                _year ? tr.yearShare : tr.diaryShare,
                framed: true,
                icon: shareBitmap,
                onPressed: _busy ? null : () => _share(days!, t),
              ),
              PixelButton(
                _sure ? tr.diaryClearSure : tr.diaryClear,
                onPressed: _clear,
              ),
            ],
          ),
        const SizedBox(height: 8),
        if (watchHasBackup(ref)) ...[
          PageText(
            '${tr.diaryNote} '
            '${tr.diaryKept(copied: ref.watch(backupProvider).note?.id != null)}',
          ),
          const SizedBox(height: 8),
          const Align(alignment: Alignment.centerLeft, child: BackupButton()),
        ] else
          PageText('${tr.diaryNote} ${tr.diaryOnlyHere}'),
      ],
    );
  }

  /// «Jueves 24 de diciembre, 18:05. Genial. Lluvia, 14°. Lo escrito.»
  String _tell(DiaryDay d, Units units) => [
    '${tr.longDate(d.date)}, ${two(d.minute ~/ 60)}:${two(d.minute % 60)}',
    tr.mood(d.mood),
    if (d.weather case final w?) '${w.sky.label}, ${units.degrees(w.temp)}°',
    if (d.note.isNotEmpty) d.note,
  ].join('. ');
}

/// Los cinco estados: color, cara y nombre.
class _Moods extends StatelessWidget {
  const _Moods({required this.chosen, required this.onChoose});

  final Mood? chosen;
  final void Function(Mood)? onChoose;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    Widget face(Mood m) => SizedBox(
      width: large ? 54 : null,
      height: 54,
      child: CustomPaint(
        size: Size.infinite,
        painter: DiaryTile(
          back: t.back,
          mood: m,
          icon: moodBitmaps[m],
          iconSide: 31.5,
          border: m == chosen ? t.text : null,
        ),
      ),
    );
    Widget button(Mood m) => Semantics(
      button: true,
      selected: m == chosen,
      inMutuallyExclusiveGroup: true,
      label: tr.mood(m),
      onTap: onChoose == null ? null : () => onChoose!(m),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChoose == null ? null : () => onChoose!(m),
        child: large
            ? Row(
                spacing: 12,
                children: [
                  face(m),
                  Expanded(
                    child: Text(tr.mood(m), style: pixelText(16, t.text)),
                  ),
                ],
              )
            : Column(
                spacing: 4,
                children: [
                  face(m),
                  Text(
                    tr.mood(m),
                    style: pixelText(15, t.text, bold: m == chosen),
                  ),
                ],
              ),
      ),
    );
    return large
        ? Column(spacing: 6, children: [for (final m in Mood.values) button(m)])
        : Row(
            spacing: 6,
            children: [for (final m in Mood.values) Expanded(child: button(m))],
          );
  }
}

class _NoteField extends StatelessWidget {
  const _NoteField({
    required this.controller,
    required this.onChanged,
    required this.onDone,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged, onDone;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: c, width: 2),
    );
    TextStyle style(double size, Color c) =>
        pixelText(size, c).copyWith(fontFamily: 'CalaPixel');
    return TextField(
      controller: controller,
      maxLength: DiaryDay.maxNote,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      style: style(17, t.text),
      cursorColor: t.text,
      decoration: InputDecoration(
        labelText: tr.diaryLine,
        labelStyle: style(16, t.soft),
        counterText: '',
        enabledBorder: border(t.mid),
        focusedBorder: border(t.text),
      ),
      onChanged: onChanged,
      onSubmitted: onDone,
    );
  }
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

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.byDate,
    required this.today,
    required this.chosen,
    required this.tell,
    required this.onChosen,
  });

  final DateTime month, today, chosen;
  final Map<DateTime, DiaryDay> byDate;
  final String Function(DiaryDay) tell;
  final void Function(DateTime) onChosen;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context), first = firstCell(month);
    final count = daysIn(month), rows = ((first + count) / 7).ceil();
    // La letra de las casillas no crece: es solo el número.
    Widget number(int n, Color color) => Text(
      '$n',
      textScaler: TextScaler.noScaling,
      style: pixelText(12, color),
    );
    Widget cell(int at) {
      final n = at - first + 1;
      if (n < 1 || n > count) return const SizedBox();
      final date = DateTime.utc(month.year, month.month, n), day = byDate[date];
      if (day == null) {
        final skipped = isSkipped(date, byDate.keys.firstOrNull, today);
        return ExcludeSemantics(
          child: CustomPaint(
            painter: DiaryTile(
              back: t.back,
              fill: skipped ? t.dim : null,
              border: date == today ? t.text : t.dim,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(7, 4, 0, 0),
              child: number(n, date == today ? t.text : t.soft),
            ),
          ),
        );
      }
      final on = date == chosen, ink = Color(day.mood.ink);
      return Semantics(
        button: true,
        selected: on,
        label: tell(day),
        onTap: () => onChosen(date),
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => onChosen(date),
          child: CustomPaint(
            painter: DiaryTile(
              back: t.back,
              mood: day.mood,
              icon: iconOf(day),
              centered: false,
              border: on ? t.text : null,
            ),
            child: Padding(
              padding: on
                  ? const EdgeInsets.fromLTRB(9, 6, 0, 0)
                  : const EdgeInsets.fromLTRB(8, 5, 0, 0),
              child: number(n, ink),
            ),
          ),
        ),
      );
    }

    return Column(
      spacing: 3,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (final letter in tr.weekLetters.split(''))
                Expanded(
                  child: Text(
                    letter,
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: pixelText(13, t.soft),
                  ),
                ),
            ],
          ),
        ),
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

/// Una fila por mes y un píxel por día.
class _YearGrid extends StatelessWidget {
  const _YearGrid({
    required this.year,
    required this.today,
    required this.byDate,
    required this.onMonth,
  });

  final int year;
  final DateTime today;
  final Map<DateTime, DiaryDay> byDate;
  final void Function(DateTime) onMonth;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return Column(
      children: [
        for (var m = 1; m <= 12; m++)
          if (DateTime.utc(year, m) case final month)
            Semantics(
              button: true,
              label:
                  '${tr.month(month)}, '
                  '${tr.daysMarked(byDate.keys.where((d) => d.year == year && d.month == m).length)}',
              onTap: () => onMonth(month),
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onMonth(month),
                child: SizedBox(
                  height: 30,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 34,
                        child: Text(
                          tr.shortMonth(month),
                          textScaler: TextScaler.noScaling,
                          style: pixelText(13, t.soft),
                        ),
                      ),
                      Expanded(
                        child: CustomPaint(
                          size: const Size(double.infinity, 26),
                          painter: _MonthRow([
                            for (var d = 1; d <= daysIn(month); d++)
                              emptyOr(
                                byDate,
                                DateTime.utc(year, m, d),
                                today,
                                t,
                              ),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

class _MonthRow extends CustomPainter {
  const _MonthRow(this.colors);

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / 31;
    for (final (i, color) in colors.indexed) {
      canvas.drawRect(
        Rect.fromLTWH(i * step, 0, step - 1.5, size.height),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_MonthRow old) => true;
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../domain/almanac.dart';
import '../../domain/city_time.dart';
import '../dates.dart';
import '../diary/diary_card.dart';
import '../home/feast_controller.dart';
import '../widgets/pixel_turn.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';
import 'live_moon.dart';
import 'moon_picture.dart';
import 'moon_row.dart';

/// Calendario lunar: la luna de cada noche del mes y los próximos cambios de fase. Se
/// calcula en el móvil y da igual que esté nublado.
class MoonScreen extends ConsumerStatefulWidget {
  const MoonScreen({
    super.key,
    required this.city,
    required this.south,
    required this.today,
    required this.day,
  });

  final CityTime city;

  /// En el hemisferio sur la luna se ve del revés.
  final bool south;
  final DateTime today, day;

  @override
  ConsumerState<MoonScreen> createState() => _MoonScreenState();
}

class _MoonScreenState extends ConsumerState<MoonScreen> {
  late DateTime _chosen = widget.day;
  late DateTime _month = DateTime.utc(_chosen.year, _chosen.month);

  CityTime get _city => widget.city;

  double _seen(double phase) => widget.south ? 1 - phase : phase;

  /// «79 % mengua» o «Luna llena, 13:17».
  String _tell(DateTime date) => switch (moonOf(_city, date).change) {
    final change? =>
      '${tr.moonChange(change.quarter)}, ${clock(_city.local(change.utc))}',
    null => '${moonMeasure(moonOf(_city, date).phase)}',
  };

  void _turn(int step) =>
      setState(() => _month = DateTime.utc(_month.year, _month.month + step));

  void _choose(DateTime date) => setState(() {
    _chosen = date;
    _month = DateTime.utc(date.year, date.month);
  });

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return ScenePage(
      title: tr.moon,
      scene: ref.watch(sceneProvider),
      children: [
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: MergeSemantics(
            child: Row(
              spacing: 16,
              children: [
                LiveMoon(_seen(moonOf(_city, _chosen).phase)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(tr.longDate(_chosen), style: pixelText(16, t.soft)),
                      Text(
                        _tell(_chosen),
                        style: pixelText(20, t.text, bold: true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                tr.month(_month),
                style: pixelText(20, t.text, bold: true),
              ),
            ),
            for (final step in const [-1, 1])
              PixelTurn(
                step < 0 ? tr.monthBefore : tr.monthAfter,
                quarters: step < 0 ? 1 : 3,
                onPressed: () => _turn(step),
              ),
          ],
        ),
        _grid(t),
        PageTitle(tr.moonNext),
        for (final change in moonChanges(_city.startOf(widget.today)).take(4))
          _changeRow(t, change),
        const SizedBox(height: 8),
        PageText(tr.moonNote),
      ],
    );
  }

  Widget _grid(Tones t) {
    final first = firstCell(_month), count = daysIn(_month);
    final rows = ((first + count) / 7).ceil();
    // La letra de las casillas no crece: es solo el número.
    Widget small(String s, double size, Color color, {bool bold = false}) =>
        Text(
          s,
          textAlign: TextAlign.center,
          textScaler: TextScaler.noScaling,
          style: pixelText(size, color, bold: bold),
        );
    Widget cell(int at) {
      final n = at - first + 1;
      if (n < 1 || n > count) return const SizedBox();
      final date = DateTime.utc(_month.year, _month.month, n);
      final on = date == _chosen, today = date == widget.today;
      final (:change, :phase) = moonOf(_city, date);
      return Semantics(
        button: true,
        selected: on,
        label:
            '${today ? '${tr.today}, ' : ''}${tr.longDate(date)}, '
            '${_tell(date)}',
        onTap: () => _choose(date),
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _choose(date),
          child: Container(
            height: 54,
            decoration: BoxDecoration(
              border: Border.all(
                color: on
                    ? t.text
                    : change != null
                    ? t.mid
                    : t.back.withValues(alpha: 0),
                width: 2,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 3,
              children: [
                small('$n', 13, today || on ? t.text : t.soft, bold: today),
                MoonPicture(_seen(phase), dot: 3),
              ],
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
                Expanded(child: small(letter, 13, t.soft)),
            ],
          ),
        ),
        for (var r = 0; r < rows; r++)
          Row(
            spacing: 3,
            children: [
              for (var c = 0; c < 7; c++) Expanded(child: cell(r * 7 + c)),
            ],
          ),
      ],
    );
  }

  Widget _changeRow(Tones t, MoonChange change) {
    final at = _city.local(change.utc);
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _choose(_city.dateOf(change.utc)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            spacing: 12,
            children: [
              MoonPicture(_seen(change.phase), dot: 3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.moonChange(change.quarter),
                      style: pixelText(17, t.text),
                    ),
                    Text(
                      '${tr.longDate(at)}, ${clock(at)}',
                      style: pixelText(15, t.soft),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

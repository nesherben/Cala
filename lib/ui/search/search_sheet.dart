import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/weather_failure.dart';
import '../../data/geocoding_api.dart';
import '../../domain/place.dart';
import '../../scene/scene_colors.dart';
import '../home/home_controller.dart';
import '../providers.dart';
import '../tester/test_lab.dart';
import '../tester/tester_screen.dart';
import '../widgets/scene_theme.dart';
import 'locate_button.dart';
import 'your_places.dart';

/// Con [colors] si se abre desde encima de los de la escena.
Future<void> showSearchSheet(
  BuildContext context, {
  ValueNotifier<SceneColors>? colors,
}) {
  colors ??= SceneTheme.notifierOf(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    shape: const RoundedRectangleBorder(),
    builder: (_) => SceneTheme(notifier: colors!, child: const SearchSheet()),
  );
}

class SearchSheet extends ConsumerStatefulWidget {
  const SearchSheet({super.key});

  @override
  ConsumerState<SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends ConsumerState<SearchSheet> {
  static const _pause = Duration(milliseconds: 400);

  Timer? _wait;
  String _asked = '';
  List<CityMatch> _found = const [];
  String? _message;
  bool _loading = false, _locating = false, _anyRemoved = false;
  bool get _busy => _loading || _locating;

  /// Con la lista llena se enseña para quitar una, sin perder lo escrito.
  bool _full = false, _writing = false;

  /// La última que se ha quitado, por si hay que devolverla.
  ({Place place, int index})? _removed;
  late final HomeController _home = ref.read(homeProvider.notifier);
  late final bool _startWriting = ref.read(homeProvider).places.length < 2;

  @override
  void dispose() {
    _wait?.cancel();
    // Al cerrar ya no se puede deshacer.
    if (_anyRemoved) unawaited(_home.tidy());
    super.dispose();
  }

  /// Ninguna ciudad empieza por arroba: no se envía.
  static bool _canSearch(String text) =>
      text.trim().length > 1 && !text.trim().startsWith('@');

  void _typed(String text) {
    _wait?.cancel();
    if (isTesterCode(text)) {
      final navigator = Navigator.of(context);
      _close();
      openTester(navigator);
      return;
    }
    if (!_canSearch(text)) {
      _asked = '';
      setState(() {
        _writing = _full = false;
        _found = const [];
        _message = null;
      });
      return;
    }
    if (!_writing || _full) {
      setState(() {
        _writing = true;
        _full = false;
        _message = null;
      });
    }
    _wait = Timer(_pause, () => _search(text));
  }

  Future<void> _search(String text) async {
    _wait?.cancel();
    final name = text.trim();
    if (!_canSearch(name) || name == _asked) return;
    _asked = name;
    setState(() => _message = tr.searching);
    var found = const <CityMatch>[];
    String? message;
    try {
      found = await ref.read(geocodingProvider).search(name);
      if (found.isEmpty) message = tr.cityNotFound;
    } on WeatherFailure catch (e) {
      // Sin red, con la ubicación tampoco habría tiempo.
      final help = e == WeatherFailure.offline
          ? tr.cannotSearch
          : tr.canUseLocation;
      message = '${e.message}. $help';
    } catch (_) {
      message = tr.cannotSearch;
    }
    // Una respuesta lenta no debe pisar a otra búsqueda más nueva.
    if (!mounted || _asked != name) return;
    if (message != null && found.isEmpty) _asked = '';
    setState(() {
      _found = found;
      _message = message;
    });
  }

  /// Si la hoja ya se está cerrando, otro `pop` quitaría la pantalla de debajo.
  void _close() {
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.pop(context);
    }
  }

  Future<void> _choose(Place place) async {
    if (identical(place, ref.read(homeProvider).place)) return _close();
    setState(() {
      _loading = true;
      _message = tr.loading;
    });
    final saved = ref.read(homeProvider).places.contains(place);
    String message;
    var full = false;
    try {
      await _home.choose(place);
      return _close();
    } on PlacesFull {
      full = true;
      message = tr.placesFull(HomeController.maxPlaces, place.name);
    } on WeatherFailure catch (e) {
      message = saved
          ? '${e.message}. ${tr.nothingSaved(place.name)}'
          : '${e.message}. ${tr.cannotLoad}';
    } catch (_) {
      message = tr.cannotLoad;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _full = full;
      _message = message;
    });
  }

  void _remove(Place place) {
    final index = _home.remove(place);
    if (index == null) return;
    setState(() {
      _removed = (place: place, index: index);
      _anyRemoved = true;
      _message = tr.removed(place.name);
      _full = false;
    });
  }

  void _undo() {
    final r = _removed!;
    _home.restore(r.place, r.index);
    setState(() {
      _removed = null;
      _message = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    final (:places, :active) = ref.watch(
      homeProvider.select((s) => (places: s.places, active: s.place)),
    );
    final showPlaces = places.isNotEmpty && (!_writing || _full);
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: c, width: 2),
    );
    return Container(
      decoration: BoxDecoration(
        color: t.back,
        border: Border(top: BorderSide(color: t.text, width: 3)),
      ),
      padding: EdgeInsets.fromLTRB(
        18,
        18,
        18,
        12 +
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                autofocus: _startWriting,
                textInputAction: TextInputAction.search,
                textCapitalization: TextCapitalization.words,
                autocorrect: false,
                style: pixelText(18, t.text).copyWith(fontFamily: 'CalaPixel'),
                cursorColor: t.text,
                decoration: InputDecoration(
                  labelText: tr.city,
                  labelStyle: pixelText(
                    17,
                    t.soft,
                  ).copyWith(fontFamily: 'CalaPixel'),
                  enabledBorder: border(t.mid),
                  focusedBorder: border(t.text),
                ),
                onChanged: _typed,
                onSubmitted: _search,
              ),
              const SizedBox(height: 8),
              if (showPlaces)
                YourPlaces(
                  places: places,
                  active: active,
                  onChoose: _busy ? null : _choose,
                  onRemove: _busy ? null : _remove,
                )
              else
                for (final m in _found)
                  InkWell(
                    onTap: _busy ? null : () => _choose(m.place),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Text(m.label, style: pixelText(17, t.text)),
                        ),
                      ),
                    ),
                  ),
              if (_message case final message?)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(message, style: pixelText(16, t.soft)),
                  ),
                ),
              if (_removed != null)
                PixelButton(
                  tr.undo,
                  framed: true,
                  onPressed: _busy ? null : _undo,
                ),
              const SizedBox(height: 8),
              LocateButton(
                onDone: _close,
                enabled: !_loading,
                onBusy: (busy) => setState(() => _locating = busy),
                onFull: () => setState(() => _full = true),
              ),
              PixelButton(tr.close, onPressed: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }
}

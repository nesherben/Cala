import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/weather_failure.dart';
import '../../data/geocoding_api.dart';
import '../home/home_controller.dart';
import '../providers.dart';
import '../widgets/scene_theme.dart';
import 'locate_button.dart';

Future<void> showSearchSheet(BuildContext context) {
  final colors = SceneTheme.notifierOf(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    shape: const RoundedRectangleBorder(),
    builder: (_) => SceneTheme(notifier: colors, child: const SearchSheet()),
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
  bool _loading = false;

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  void _typed(String text) {
    _wait?.cancel();
    if (text.trim().length < 2) {
      _asked = '';
      setState(() {
        _found = const [];
        _message = null;
      });
      return;
    }
    _wait = Timer(_pause, () => _search(text));
  }

  Future<void> _search(String text) async {
    _wait?.cancel();
    final name = text.trim();
    if (name.isEmpty || name == _asked) return;
    _asked = name;
    setState(() => _message = 'Buscando');
    var found = const <CityMatch>[];
    String? message;
    try {
      found = await ref.read(geocodingProvider).search(name);
      if (found.isEmpty) message = 'No encuentro esa ciudad.';
    } on WeatherFailure catch (e) {
      message = '${e.message}. Puedes usar tu ubicación.';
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

  Future<void> _choose(CityMatch match) async {
    setState(() {
      _loading = true;
      _message = 'Cargando';
    });
    try {
      await ref.read(homeProvider.notifier).choose(match.place);
      _close();
    } on WeatherFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = '${e.message}. No he podido cargar el tiempo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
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
                autofocus: true,
                textInputAction: TextInputAction.search,
                textCapitalization: TextCapitalization.words,
                autocorrect: false,
                style: pixelText(18, t.text).copyWith(fontFamily: 'CalaPixel'),
                cursorColor: t.text,
                decoration: InputDecoration(
                  labelText: 'Ciudad',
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
              for (final m in _found)
                InkWell(
                  onTap: _loading ? null : () => _choose(m),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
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
              const SizedBox(height: 8),
              LocateButton(onDone: _close),
              PixelButton('Cerrar', onPressed: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }
}

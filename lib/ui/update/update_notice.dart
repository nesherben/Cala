import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../scene/bitmaps.dart';
import '../widgets/scene_theme.dart';
import '../widgets/sky_icon.dart';
import 'cat_progress.dart';
import 'update_controller.dart';

/// Aviso de versión nueva, bajo la escena: una sola fila. En la versión de Play no aparece
/// nunca.
class UpdateNotice extends ConsumerStatefulWidget {
  const UpdateNotice({super.key});

  @override
  ConsumerState<UpdateNotice> createState() => _UpdateNoticeState();
}

class _UpdateNoticeState extends ConsumerState<UpdateNotice> {
  /// Por dónde iba al cancelar, mientras el gato se cae.
  double? _fallingFrom;
  double _reached = 0;
  Timer? _fall;

  void _cancel() {
    unawaited(ref.read(updateProvider.notifier).cancel());
    if (MediaQuery.disableAnimationsOf(context)) return;
    setState(() => _fallingFrom = _reached);
    _fall = Timer(CatProgress.fall, () => setState(() => _fallingFrom = null));
  }

  @override
  void dispose() {
    _fall?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(updateProvider), t = SceneTheme.of(context);
    final update = ref.read(updateProvider.notifier);
    final going =
        s.phase == UpdatePhase.downloading || s.phase == UpdatePhase.waiting;
    _reached = going ? s.progress ?? _reached : 0;
    final falling = _fallingFrom != null;
    if (s.hidden && !falling) return const SizedBox.shrink();
    final List<Widget> row;
    if (falling || going) {
      row = [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CatProgress(
                progress: _fallingFrom ?? _reached,
                pace: falling
                    ? CatPace.falling
                    : s.phase == UpdatePhase.waiting
                    ? CatPace.sitting
                    : CatPace.running,
              ),
              const SizedBox(height: 3),
              Text(
                falling
                    ? tr.updateCancelled
                    : s.phase == UpdatePhase.waiting
                    ? tr.updateWaiting(s.version)
                    : tr.updateDownloading(s.version, s.progress),
                style: pixelText(14, t.text),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Sigue en su sitio al caerse el gato, para que la barra no se mueva.
        PixelButton(tr.cancel, onPressed: falling ? null : _cancel),
      ];
    } else {
      final (text, action, onPressed) = switch (s.phase) {
        UpdatePhase.available => (
          tr.updateAvailable(s.version),
          tr.update,
          update.download,
        ),
        UpdatePhase.ready => (
          tr.updateReady(s.version),
          tr.install,
          update.install,
        ),
        UpdatePhase.failed => (tr.updateFailed, tr.retry, update.download),
        _ => (null, null, null),
      };
      if (text == null) return const SizedBox.shrink();
      row = [
        Expanded(child: Text(text, style: pixelText(16, t.text))),
        const SizedBox(width: 8),
        PixelButton(action!, filled: true, onPressed: onPressed),
        IconButton(
          onPressed: update.hide,
          tooltip: tr.notNow,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: PixelIcon(closeBitmap, color: t.soft, size: 14),
        ),
      ];
    }
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: t.dim, width: 2),
        ),
      ),
      child: Row(children: row),
    );
  }
}

/// Versión instalada y búsqueda a mano, en «Fuentes y privacidad».
class UpdateSection extends ConsumerWidget {
  const UpdateSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(updateProvider), t = SceneTheme.of(context);
    final result = switch (s.phase) {
      UpdatePhase.none => tr.updateNone,
      UpdatePhase.unknown => tr.updateUnknown,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr.version(s.installed), style: pixelText(16, t.text)),
        if (result != null)
          Semantics(
            liveRegion: true,
            child: Text(result, style: pixelText(16, t.text)),
          ),
        const UpdateNotice(),
        const SizedBox(height: 4),
        PixelButton(
          s.phase == UpdatePhase.checking ? tr.searching : tr.updateSearch,
          framed: true,
          onPressed: s.phase == UpdatePhase.checking
              ? null
              : () => ref.read(updateProvider.notifier).check(byHand: true),
        ),
      ],
    );
  }
}

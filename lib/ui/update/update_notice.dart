import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../widgets/scene_theme.dart';
import 'update_controller.dart';

/// Aviso de versión nueva, bajo la escena. En la versión de Play no aparece nunca.
class UpdateNotice extends ConsumerWidget {
  const UpdateNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(updateProvider);
    final update = ref.read(updateProvider.notifier);
    final (text, action, onPressed) = switch (s.phase) {
      UpdatePhase.available => (
        tr.updateAvailable(s.version),
        tr.update,
        update.download,
      ),
      UpdatePhase.downloading => (
        tr.updateDownloading(s.version, s.progress),
        null,
        null,
      ),
      UpdatePhase.waiting => (tr.updateWaiting(s.version), null, null),
      UpdatePhase.ready => (
        tr.updateReady(s.version),
        tr.install,
        update.install,
      ),
      UpdatePhase.failed => (tr.updateFailed, tr.retry, update.download),
      _ => (null, null, null),
    };
    if (text == null || s.hidden) return const SizedBox.shrink();
    final t = SceneTheme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      decoration: BoxDecoration(border: Border.all(color: t.mid, width: 2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: pixelText(17, t.text)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            children: [
              if (action != null)
                PixelButton(action, filled: true, onPressed: onPressed),
              PixelButton(
                action == null ? tr.cancel : tr.notNow,
                onPressed: action == null ? update.cancel : update.hide,
              ),
            ],
          ),
        ],
      ),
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

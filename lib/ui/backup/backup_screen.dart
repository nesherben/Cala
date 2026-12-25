import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../domain/backup.dart';
import '../../scene/bitmaps.dart';
import '../home/feast_controller.dart';
import '../providers.dart';
import '../widgets/pixel_card.dart';
import '../widgets/pixel_toggle.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';
import 'backup_controller.dart';

/// «Copia del 25 de diciembre a las 14:30», o que no la hay.
String backupSummary(BackupNote? note) => switch (note) {
  null => tr.driveOff,
  (:final saved?, :final days, auto: _, pending: _, id: _) => tr.driveCopy(
    saved.toLocal(),
    days,
  ),
  _ => tr.driveNone,
};

/// Lleva a la copia desde el diario. No ocupa nada en la versión de GitHub.
class BackupButton extends ConsumerWidget {
  const BackupButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelButton(
    tr.driveTitle,
    framed: true,
    icon: cloudUpBitmap,
    onPressed: () => openScenePage(context, const BackupScreen()),
  );
}

/// La copia del diario en el Google Drive de cada persona.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _sure = false;

  void _do(Future<void> Function() job) {
    setState(() => _sure = false);
    unawaited(job());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(backupProvider);
    final backup = ref.read(backupProvider.notifier);
    final (:note, :job, :problem, :missing, :restored) = state;
    final idle = job == null;
    final tell = switch ((job, problem, restored)) {
      (final j?, _, _) => tr.driveDoing(j),
      (_, final p?, _) when p != BackupProblem.cancelled => tr.driveProblem(p),
      (_, _, final n?) => tr.driveRestored(n),
      _ => null,
    };
    return ScenePage(
      title: tr.driveTitle,
      scene: ref.watch(sceneProvider),
      children: [
        PageText(tr.driveIntro),
        const SizedBox(height: 8),
        PixelCard(
          icon: cloudUpBitmap,
          title: 'Google Drive',
          text: backupSummary(note),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (tell != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Semantics(liveRegion: true, child: PageText(tell)),
                ),
              if (note == null)
                PixelButton(
                  tr.driveConnect,
                  framed: true,
                  onPressed: idle ? () => _do(backup.connect) : null,
                )
              else ...[
                if (missing > 0 && idle) PageText(tr.driveMissing(missing)),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    PixelButton(
                      tr.driveSave,
                      framed: true,
                      onPressed: idle ? () => _do(backup.save) : null,
                    ),
                    PixelButton(
                      tr.driveRestore,
                      framed: true,
                      icon: downloadBitmap,
                      onPressed: idle ? () => _do(backup.restore) : null,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                PixelToggle(
                  tr.driveAuto,
                  on: note.auto,
                  onChanged: () => _do(backup.toggleAuto),
                ),
              ],
            ],
          ),
        ),
        PageText(tr.driveNote),
        if (note != null) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PixelButton(
                tr.driveDisconnect,
                framed: true,
                onPressed: idle ? () => _do(backup.disconnect) : null,
              ),
              if (note.id != null)
                PixelButton(
                  _sure ? tr.driveDeleteSure : tr.driveDelete,
                  onPressed: !idle
                      ? null
                      : _sure
                      ? () => _do(backup.delete)
                      : () => setState(() => _sure = true),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// En «Ajustes».
class BackupCard extends ConsumerWidget {
  const BackupCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelCard(
    icon: cloudUpBitmap,
    title: tr.driveTitle,
    text: backupSummary(ref.watch(backupProvider).note),
    child: Align(
      alignment: Alignment.centerLeft,
      child: PixelButton(
        tr.driveOpen,
        framed: true,
        onPressed: () => openScenePage(context, const BackupScreen()),
      ),
    ),
  );
}

/// Si esta versión guarda copias.
bool watchHasBackup(WidgetRef ref) => ref.watch(driveBackupProvider) != null;

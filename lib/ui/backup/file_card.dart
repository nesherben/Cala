import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../data/drive_backup.dart';
import '../../domain/backup.dart';
import '../../scene/bitmaps.dart';
import '../diary/diary_controller.dart';
import '../providers.dart';
import '../widgets/pixel_card.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';

/// Guarda el diario en un archivo o lo trae de otro móvil. En las dos versiones, sin cuenta.
class DiaryFileCard extends ConsumerStatefulWidget {
  const DiaryFileCard({super.key});

  @override
  ConsumerState<DiaryFileCard> createState() => _DiaryFileCardState();
}

class _DiaryFileCardState extends ConsumerState<DiaryFileCard> {
  bool _busy = false;
  String? _news;

  /// [job] dice cómo ha ido, o `null` si se ha cerrado la ventana.
  Future<void> _do(Future<String?> Function() job) async {
    setState(() {
      _busy = true;
      _news = null;
    });
    String? news;
    try {
      news = await job();
    } on BackupException catch (e) {
      news = e.problem == BackupProblem.newer
          ? tr.driveProblem(BackupProblem.newer)
          : tr.fileUnreadable;
    } catch (_) {
      news = tr.fileFailed;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _news = news;
      });
    }
  }

  Future<String?> _save() async {
    final days = await ref.read(diaryProvider.notifier).read();
    return await ref.read(diaryFileProvider).save(days)
        ? tr.fileSaved(days.length)
        : null;
  }

  Future<String?> _open() async {
    final diary = ref.read(diaryProvider.notifier);
    final file = ref.read(diaryFileProvider);
    final found = await file.open();
    if (found == null) return null;
    final before = (await diary.read()).length;
    await diary.add(found);
    return tr.fileAdded((await diary.read()).length - before);
  }

  @override
  Widget build(BuildContext context) {
    final any = ref.watch(diaryProvider)?.isNotEmpty ?? false;
    return PixelCard(
      icon: pageBitmap,
      title: tr.fileTitle,
      text: tr.fileText,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          if (_news case final s?)
            Semantics(liveRegion: true, child: PageText(s)),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (any)
                PixelButton(
                  tr.fileSave,
                  framed: true,
                  onPressed: _busy ? null : () => unawaited(_do(_save)),
                ),
              PixelButton(
                tr.fileOpen,
                framed: true,
                icon: downloadBitmap,
                onPressed: _busy ? null : () => unawaited(_do(_open)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

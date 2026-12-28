import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../scene/bitmaps.dart';
import '../home/home_controller.dart';
import '../providers.dart';
import '../rain/rain_alerts_controller.dart';
import 'pixel_card.dart';
import 'scene_page.dart';
import 'scene_theme.dart';

/// «Seguir mi ubicación», igual en «Ajustes» y en «Widgets». Sin «Mi ubicación» entre las
/// ciudades no hay a quién seguir.
class FollowCard extends ConsumerWidget {
  const FollowCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(followHereProvider);
    final has = ref.watch(
      homeProvider.select((s) => s.places.any((p) => p.isHere)),
    );
    if (!has) return const SizedBox.shrink();
    Future<void> change() async {
      // Google Play lo exige así: explicarlo y que se acepte, antes de que pregunte Android.
      if (!state.on && !await _explain(context)) return;
      await ref.read(followHereProvider.notifier).toggle();
    }

    return PixelSwitchCard(
      icon: pinBitmap,
      title: tr.followHere,
      text: tr.followHereNote,
      on: state.on,
      onChanged: () => unawaited(change()),
      child: state.denied
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  child: PageText(tr.followHereDenied),
                ),
                PixelButton(
                  tr.openAppSettings,
                  framed: true,
                  onPressed: ref.read(locationProvider).openAppSettings,
                ),
              ],
            )
          : null,
    );
  }

  static Future<bool> _explain(BuildContext context) async {
    final colors = SceneTheme.notifierOf(context);
    return await showDialog<bool>(
          context: context,
          builder: (_) =>
              SceneTheme(notifier: colors, child: const _Explanation()),
        ) ??
        false;
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation();

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return Dialog(
      backgroundColor: t.back,
      insetPadding: const EdgeInsets.all(18),
      shape: RoundedRectangleBorder(side: BorderSide(color: t.soft, width: 2)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Semantics(
              header: true,
              child: Text(
                tr.followHereTitle,
                style: pixelText(21, t.text, bold: true),
              ),
            ),
            for (final s in tr.followHereWhy)
              Text(s, style: pixelText(16, t.text)),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                PixelButton(
                  tr.notNow,
                  framed: true,
                  onPressed: () => Navigator.pop(context, false),
                ),
                PixelButton(
                  tr.goOn,
                  framed: true,
                  filled: true,
                  onPressed: () => Navigator.pop(context, true),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

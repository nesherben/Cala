import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../home/feast_controller.dart';
import '../home/landscape_controller.dart';
import '../home/home_controller.dart';
import '../providers.dart';
import '../units/units_controller.dart';
import '../widgets/pixel_toggle.dart';
import '../widgets/scene_theme.dart';
import 'share_card.dart';
import 'share_spot_controller.dart';

/// «Compartir» la escena que se está viendo.
class ShareButton extends ConsumerStatefulWidget {
  const ShareButton({super.key});

  @override
  ConsumerState<ShareButton> createState() => _ShareButtonState();
}

class _ShareButtonState extends ConsumerState<ShareButton> {
  bool _busy = false, _failed = false;

  Future<void> _share() async {
    final state = ref.read(homeProvider),
        view = state.view,
        place = state.place;
    if (view == null || place == null) return;
    ref.read(homeProvider.notifier).pause();
    final sharer = ref.read(imageSharerProvider);
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      // La ubicación del móvil no se cuenta a nadie si no se ha encendido.
      final city = !place.isHere
          ? place.name
          : ref.read(shareSpotProvider)
          ? place.spot
          : null;
      final units = ref.read(unitsProvider);
      final now = ref.read(clockProvider)();
      await sharer.share(
        await renderShareCard(
          view,
          city: city,
          units: units,
          now: now,
          feast: ref.read(feastProvider),
          land: ref.read(landscapeProvider),
        ),
      );
    } catch (_) {
      _failed = true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final place = ref.watch(homeProvider.select((s) => s.place));
    // Con la letra muy grande no caben uno al lado del otro.
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flex(
          direction: large ? Axis.vertical : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: large
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          spacing: large ? 0 : 14,
          children: [
            PixelButton(
              tr.share,
              framed: true,
              onPressed: _busy ? null : _share,
            ),
            if (place != null && place.isHere && place.spot != null)
              Flexible(
                flex: large ? 0 : 1,
                child: PixelToggle(
                  tr.shareSpot,
                  on: ref.watch(shareSpotProvider),
                  onChanged: ref.read(shareSpotProvider.notifier).toggle,
                ),
              ),
          ],
        ),
        if (_failed)
          Semantics(
            liveRegion: true,
            child: Text(
              tr.cannotShare,
              style: pixelText(16, SceneTheme.of(context).text),
            ),
          ),
      ],
    );
  }
}

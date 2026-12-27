import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../domain/landscape.dart';
import '../../scene/bitmaps.dart';
import '../backup/backup_screen.dart';
import '../home/feast_controller.dart';
import '../home/home_controller.dart';
import '../home/landscape_controller.dart';
import '../providers.dart';
import '../rain/rain_alerts_controller.dart';
import '../share/share_spot_controller.dart';
import '../sound/sound_controller.dart';
import '../units/units_cards.dart';
import '../widgets/pixel_card.dart';
import '../widgets/pixel_options.dart';
import '../widgets/pixel_toggle.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';

class SettingsButton extends ConsumerWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelTile(
    tr.settings,
    icon: slidersBitmap,
    onPressed: () {
      ref.read(homeProvider.notifier).pause();
      openScenePage(context, const SettingsScreen());
    },
  );
}

/// Unidades, adornos, sonido y compartir. Cada toque se aplica y se guarda al
/// momento.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ScenePage(
    title: tr.settings,
    scene: ref.watch(sceneProvider),
    children: [
      PageTitle(tr.units),
      const UnitsCards(),
      PageTitle(tr.general),
      const BackupCard(),
      const _LandscapeCard(),
      _NotifyCard(
        weatherNoticeOnProvider,
        icon: phoneBitmap,
        title: tr.weatherNotice,
        label: tr.weatherNoticeOn,
        note: tr.weatherNoticeNote,
      ),
      _NotifyCard(
        rainAlertsOnProvider,
        icon: dropBitmap,
        title: tr.rainAlerts,
        label: tr.rainAlertsOn,
        note: tr.rainAlertsNote,
      ),
      _NotifyCard(
        newsAlertsOnProvider,
        icon: megaphoneBitmap,
        title: tr.newsAlerts,
        label: tr.newsAlertsOn,
        note: tr.newsAlertsNote,
      ),
      const _BatteryCard(),
      for (final (icon, title, label, note, on, toggle) in [
        (
          lanternBitmap,
          tr.festive,
          tr.festiveOn,
          tr.festiveNote,
          ref.watch(festiveProvider),
          ref.read(festiveProvider.notifier).toggle,
        ),
        (
          soundOnBitmap,
          tr.soundTitle,
          tr.sound,
          tr.soundNote,
          ref.watch(soundProvider),
          ref.read(soundProvider.notifier).toggle,
        ),
        (
          shareBitmap,
          tr.share,
          tr.shareSpot,
          tr.shareNote,
          ref.watch(shareSpotProvider),
          ref.read(shareSpotProvider.notifier).toggle,
        ),
      ])
        PixelCard(
          icon: icon,
          title: title,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PixelToggle(label, on: on, onChanged: toggle),
              PageText(note),
            ],
          ),
        ),
    ],
  );
}

class _LandscapeCard extends ConsumerWidget {
  const _LandscapeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelCard(
    icon: peaksBitmap,
    title: tr.landscape,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PixelOptions(
          LandscapeChoice.values,
          chosen: ref.watch(landscapeChoiceProvider),
          label: tr.landscapeName,
          onChoose: ref.read(landscapeChoiceProvider.notifier).choose,
        ),
        const SizedBox(height: 10),
        PageText(tr.landscapeNote),
      ],
    ),
  );
}

/// Solo si hay algo encendido que Android pueda retrasar para ahorrar batería.
class _BatteryCard extends ConsumerWidget {
  const _BatteryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = [
      weatherNoticeOnProvider,
      rainAlertsOnProvider,
      newsAlertsOnProvider,
    ].map((p) => ref.watch(p).on).toList().contains(true);
    if (!on || !ref.watch(batteryStateProvider).held) {
      return const SizedBox.shrink();
    }
    return PixelCard(
      icon: clockBitmap,
      title: tr.battery,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageText(tr.batteryNote),
          PixelButton(
            tr.openAppSettings,
            framed: true,
            onPressed: ref.read(locationProvider).openAppSettings,
          ),
        ],
      ),
    );
  }
}

/// Con permiso para notificar. Si Android lo niega, se dice y se abren sus ajustes.
class _NotifyCard extends ConsumerWidget {
  const _NotifyCard(
    this.provider, {
    required this.icon,
    required this.title,
    required this.label,
    required this.note,
  });

  final NotifierProvider<NotifyController, NotifyState> provider;
  final List<String> icon;
  final String title, label, note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(provider);
    return PixelCard(
      icon: icon,
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PixelToggle(
            label,
            on: state.on,
            onChanged: ref.read(provider.notifier).toggle,
          ),
          if (state.denied) ...[
            Semantics(liveRegion: true, child: PageText(tr.rainAlertsDenied)),
            PixelButton(
              tr.openAppSettings,
              framed: true,
              onPressed: ref.read(locationProvider).openAppSettings,
            ),
          ],
          PageText(note),
        ],
      ),
    );
  }
}

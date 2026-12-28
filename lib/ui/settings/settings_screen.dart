import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../domain/alert_plan.dart';
import '../../domain/landscape.dart';
import '../../scene/bitmaps.dart';
import '../backup/backup_screen.dart';
import '../home/feast_controller.dart';
import '../home/home_controller.dart';
import '../home/landscape_controller.dart';
import '../home/lcd_controller.dart';
import '../home/towns_controller.dart';
import '../providers.dart';
import '../rain/rain_alerts_controller.dart';
import '../share/share_spot_controller.dart';
import '../sound/sound_controller.dart';
import '../units/units_cards.dart';
import '../widgets/follow_card.dart';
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

/// Por temas: cómo se ve, de qué avisa, las unidades y lo demás. Cada toque se aplica y se
/// guarda al momento.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ScenePage(
    title: tr.settings,
    scene: ref.watch(sceneProvider),
    children: [
      PageTitle(tr.look),
      PixelSwitchCard(
        icon: lcdBitmap,
        title: tr.lcd,
        text: tr.lcdNote,
        on: ref.watch(lcdProvider),
        onChanged: ref.read(lcdProvider.notifier).toggle,
      ),
      const _LandscapeCard(),
      PixelSwitchCard(
        icon: townBitmap,
        title: tr.towns,
        text: tr.townsNote,
        on: ref.watch(townsProvider),
        onChanged: ref.read(townsProvider.notifier).toggle,
      ),
      PixelSwitchCard(
        icon: lanternBitmap,
        title: tr.festive,
        text: tr.festiveNote,
        on: ref.watch(festiveProvider),
        onChanged: ref.read(festiveProvider.notifier).toggle,
      ),
      PageTitle(tr.notices),
      _NotifyCard(
        weatherNoticeOnProvider,
        icon: phoneBitmap,
        title: tr.weatherNotice,
        note: tr.weatherNoticeNote,
      ),
      _NotifyCard(
        weatherAlertsOnProvider,
        icon: megaphoneBitmap,
        title: tr.weatherAlerts,
        note: tr.weatherAlertsNote,
        more: const _AlertPlan(),
      ),
      const _BatteryCard(),
      PageTitle(tr.units),
      const UnitsCards(),
      PageTitle(tr.general),
      const FollowCard(),
      PixelSwitchCard(
        icon: soundOnBitmap,
        title: tr.sound,
        text: tr.soundNote,
        on: ref.watch(soundProvider),
        onChanged: ref.read(soundProvider.notifier).toggle,
      ),
      PixelSwitchCard(
        icon: shareBitmap,
        title: tr.shareSpot,
        text: tr.shareNote,
        on: ref.watch(shareSpotProvider),
        onChanged: ref.read(shareSpotProvider.notifier).toggle,
      ),
      const BackupCard(),
    ],
  );
}

class _LandscapeCard extends ConsumerWidget {
  const _LandscapeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(landscapeChoiceProvider);
    Widget options(List<LandscapeChoice> values) => PixelOptions(
      values,
      even: true,
      chosen: chosen,
      label: tr.landscapeName,
      onChoose: ref.read(landscapeChoiceProvider.notifier).choose,
    );
    return PixelFoldCard(
      icon: peaksBitmap,
      title: tr.landscape,
      text: tr.landscapeName(chosen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          options(const [LandscapeChoice.auto]),
          const SizedBox(height: 4),
          options([
            for (final l in LandscapeChoice.values)
              if (l != LandscapeChoice.auto) l,
          ]),
          const SizedBox(height: 10),
          PageText(tr.landscapeNote),
        ],
      ),
    );
  }
}

/// Solo si hay algo encendido que Android pueda retrasar para ahorrar batería.
class _BatteryCard extends ConsumerWidget {
  const _BatteryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = [
      weatherNoticeOnProvider,
      weatherAlertsOnProvider,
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
    required this.note,
    this.more,
  });

  /// Lo que se elige una vez encendido.
  final Widget? more;
  final NotifierProvider<NotifyController, NotifyState> provider;
  final List<String> icon;
  final String title, note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(provider);
    return PixelSwitchCard(
      icon: icon,
      title: title,
      text: note,
      on: state.on,
      onChanged: ref.read(provider.notifier).toggle,
      child: state.denied
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(liveRegion: true, child: PageText(tr.alertsDenied)),
                PixelButton(
                  tr.openAppSettings,
                  framed: true,
                  onPressed: ref.read(locationProvider).openAppSettings,
                ),
              ],
            )
          : state.on
          ? more
          : null,
    );
  }
}

class _AlertPlan extends ConsumerWidget {
  const _AlertPlan();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(alertPlanProvider);
    final change = ref.read(alertPlanProvider.notifier).change;
    Widget hours(List<int> values, int chosen, ValueChanged<int> onChoose) =>
        PixelOptions(
          values,
          even: true,
          chosen: chosen,
          label: tr.clock,
          onChoose: onChoose,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelToggle(
          tr.alertsDaily,
          atEnd: true,
          on: plan.daily,
          onChanged: () => change(daily: !plan.daily),
        ),
        Text(
          tr.alertsDailyNote,
          style: pixelText(15, SceneTheme.of(context).soft),
        ),
        const SizedBox(height: 8),
        PixelToggle(
          tr.alertsAir,
          atEnd: true,
          on: plan.air,
          onChanged: () => change(air: !plan.air),
        ),
        const SizedBox(height: 8),
        PageText(tr.alertsFrom),
        hours(alertsFrom, plan.from, (h) => change(from: h)),
        const SizedBox(height: 12),
        PageText(tr.alertsTo),
        hours(alertsTo, plan.to, (h) => change(to: h)),
      ],
    );
  }
}

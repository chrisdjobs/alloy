import 'dart:async';

import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Player appearance: the look of the full now-playing screen.
///
/// Every control reads its value from the settings and stores changes through
/// the settings notifier.
class PlayerAppearanceScreen extends ConsumerWidget {
  /// Creates the player appearance screen.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return SettingsSubScreen(
      title: l10n.playerTitle,
      children: [
        SettingsSection(title: l10n.playerBackgroundSection),
        SettingsToggleRow(
          title: l10n.playerTintWithCover,
          subtitle: l10n.playerTintWithCoverSubtitle,
          value: settings.playerTintWithCover,
          onChanged: (enabled) =>
              unawaited(notifier.setPlayerTintWithCover(enabled)),
        ),
        _ChipSection(
          chips: _chips<PlayerBackground>(
            values: PlayerBackground.values,
            labels: [
              l10n.optionBlurredCover,
              l10n.playerBackgroundGradient,
              l10n.playerBackgroundBlack,
            ],
            selected: settings.playerBackground,
            onSelected: (value) =>
                unawaited(notifier.setPlayerBackground(value)),
          ),
        ),
        _ChipSection(
          title: l10n.playerMotion,
          chips: _chips<PlayerMotion>(
            values: PlayerMotion.values,
            labels: [
              l10n.playerMotionStill,
              l10n.playerMotionSlow,
              l10n.playerMotionNormal,
              l10n.playerMotionFast,
            ],
            selected: settings.playerMotion,
            onSelected: (value) => unawaited(notifier.setPlayerMotion(value)),
          ),
        ),
        _SliderSection(
          title: l10n.playerBlur,
          label: '${settings.playerBlur.round()}',
          value: settings.playerBlur,
          max: 50,
          onChanged: notifier.previewPlayerBlur,
          onChangeEnd: () => unawaited(notifier.persistPlayerBlur()),
        ),
        _SliderSection(
          title: l10n.playerDarken,
          label: '${(settings.playerDarken * 100).round()}%',
          value: settings.playerDarken,
          max: 1,
          onChanged: notifier.previewPlayerDarken,
          onChangeEnd: () => unawaited(notifier.persistPlayerDarken()),
        ),
        SettingsSection(title: l10n.playerControlsSection),
        _ChipSection(
          title: l10n.playerProgressBar,
          chips: _chips<PlayerProgressBar>(
            values: PlayerProgressBar.values,
            labels: [
              l10n.playerProgressMaterial,
              l10n.playerProgressThin,
              l10n.playerProgressWave,
              l10n.playerProgressSongWaveform,
            ],
            selected: settings.playerProgressBar,
            onSelected: (value) =>
                unawaited(notifier.setPlayerProgressBar(value)),
          ),
        ),
        _ChipSection(
          title: l10n.playerHandle,
          chips: _chips<PlayerHandle>(
            values: PlayerHandle.values,
            labels: [l10n.optionNone, l10n.optionCircle, l10n.optionPill],
            selected: settings.playerHandle,
            onSelected: (value) => unawaited(notifier.setPlayerHandle(value)),
          ),
        ),
        _ChipSection(
          title: l10n.playButtonSection,
          chips: _chips<PlayerPlayButton>(
            values: PlayerPlayButton.values,
            labels: [
              l10n.optionCircle,
              l10n.optionRounded,
              l10n.playerPlayOutline,
              l10n.playerPlayIconOnly,
            ],
            selected: settings.playerPlayButton,
            onSelected: (value) =>
                unawaited(notifier.setPlayerPlayButton(value)),
          ),
        ),
        _ChipSection(
          title: l10n.playerSize,
          chips: _chips<PlayerSize>(
            values: PlayerSize.values,
            labels: [l10n.optionSmall, l10n.optionMedium, l10n.optionLarge],
            selected: settings.playerSize,
            onSelected: (value) => unawaited(notifier.setPlayerSize(value)),
          ),
        ),
        _ChipSection(
          title: l10n.previousNext,
          chips: _chips<PlayerSize>(
            values: PlayerSize.values,
            labels: [l10n.optionSmall, l10n.optionMedium, l10n.optionLarge],
            selected: settings.playerPreviousNextSize,
            onSelected: (value) =>
                unawaited(notifier.setPlayerPreviousNextSize(value)),
          ),
        ),
        _ChipSection(
          title: l10n.playerHold,
          description: l10n.playerHoldDescription,
          chips: _chips<int>(
            values: const [5, 10, 15, 30],
            labels: const ['5 s', '10 s', '15 s', '30 s'],
            selected: settings.playerHoldSeconds,
            onSelected: (value) =>
                unawaited(notifier.setPlayerHoldSeconds(value)),
          ),
        ),
        SettingsSection(title: l10n.playerInfoSection),
        _ChipSection(
          title: l10n.playerTechnicalLine,
          description: l10n.playerTechnicalLineDescription,
          chips: [
            for (final item in PlayerTechnicalLineItem.values)
              AppChoiceChip(
                label: _technicalLineLabel(l10n, item),
                selected: settings.playerTechnicalLine.contains(item),
                onTap: () {
                  final next = [...settings.playerTechnicalLine];
                  if (!next.remove(item)) next.add(item);
                  unawaited(notifier.setPlayerTechnicalLine(next));
                },
              ),
          ],
        ),
        _ChipSection(
          title: l10n.playerVolumeBar,
          description: l10n.playerVolumeBarDescription,
          chips: _chips<PlayerVolumeBar>(
            values: PlayerVolumeBar.values,
            labels: [
              l10n.optionOff,
              l10n.playerVolumeBelow,
              l10n.playerVolumeBesideCover,
              l10n.playerVolumeButton,
            ],
            selected: settings.playerVolumeBar,
            onSelected: (value) =>
                unawaited(notifier.setPlayerVolumeBar(value)),
          ),
        ),
        _ChipSection(
          title: l10n.playerMeterOverCover,
          description: l10n.playerMeterDescription,
          chips: _chips<PlayerMeter>(
            values: PlayerMeter.values,
            labels: [
              l10n.optionNone,
              l10n.playerMeterSpectrum,
              l10n.playerMeterPeaks,
              l10n.playerMeterLoudness,
            ],
            selected: settings.playerMeter,
            onSelected: (value) => unawaited(notifier.setPlayerMeter(value)),
          ),
        ),
        SettingsSection(title: l10n.lyrics),
        _ChipSection(
          title: l10n.playerLyricsButtonOpens,
          chips: _chips<PlayerLyricsButtonOpens>(
            values: PlayerLyricsButtonOpens.values,
            labels: [l10n.playerLyricsInPlayer, l10n.playerLyricsFullScreen],
            selected: settings.playerLyricsButtonOpens,
            onSelected: (value) =>
                unawaited(notifier.setPlayerLyricsButtonOpens(value)),
          ),
        ),
        _ChipSection(
          title: l10n.playerLyricsTextSize,
          chips: _chips<PlayerSize>(
            values: PlayerSize.values,
            labels: [l10n.optionSmall, l10n.optionMedium, l10n.optionLarge],
            selected: settings.playerLyricsTextSize,
            onSelected: (value) =>
                unawaited(notifier.setPlayerLyricsTextSize(value)),
          ),
        ),
      ],
    );
  }
}

/// Chips for [values], labeled in the same order and picked when equal to
/// [selected].
List<Widget> _chips<T>({
  required List<T> values,
  required List<String> labels,
  required T selected,
  required ValueChanged<T> onSelected,
}) {
  return [
    for (var index = 0; index < values.length; index++)
      AppChoiceChip(
        label: labels[index],
        selected: values[index] == selected,
        onTap: () => onSelected(values[index]),
      ),
  ];
}

/// Localized label of a technical line [item].
String _technicalLineLabel(
  AppLocalizations l10n,
  PlayerTechnicalLineItem item,
) {
  return switch (item) {
    PlayerTechnicalLineItem.khz => l10n.playerTechnicalKhz,
    PlayerTechnicalLineItem.kbps => l10n.playerTechnicalKbps,
    PlayerTechnicalLineItem.format => l10n.playerTechnicalFormat,
    PlayerTechnicalLineItem.position => l10n.playerTechnicalPosition,
  };
}

/// Section header, optional caption and a wrap of choice chips.
class _ChipSection extends StatelessWidget {
  const new({required this.chips, this.title, this.description});

  /// Uppercase header above the chips, if any.
  final String? title;

  /// Caption between the header and the chips, if any.
  final String? description;

  /// Chips laid out in a wrap.
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title case final title?) SettingsSection(title: title),
        if (description case final description?)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              0,
            ),
            child: Text(
              description,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            0,
          ),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: chips,
          ),
        ),
      ],
    );
  }
}

/// Slider of the player background with its value drawn on the right.
class _SliderSection extends StatelessWidget {
  const new({
    required this.title,
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
    required this.onChangeEnd,
  });

  /// Slider label.
  final String title;

  /// Value drawn on the right, already formatted.
  final String label;

  /// Value that fills the track, between 0 and [max].
  final double value;

  /// Value that fills the whole track.
  final double max;

  /// Called as the thumb moves.
  final ValueChanged<double> onChanged;

  /// Called once the thumb is released.
  final VoidCallback onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.page,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppTextStyles.title)),
              Text(
                label,
                style: AppTextStyles.label.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: accent,
              inactiveTrackColor: AppColors.outline,
              thumbColor: accent,
              overlayColor: accent.withValues(alpha: 0.16),
            ),
            child: Slider(
              value: value,
              max: max,
              onChanged: onChanged,
              onChangeEnd: (_) => onChangeEnd(),
            ),
          ),
        ],
      ),
    );
  }
}

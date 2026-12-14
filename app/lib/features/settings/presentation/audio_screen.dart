import 'dart:async';

import 'package:alloy/features/player/domain/playback_rate.dart';
import 'package:alloy/features/settings/presentation/settings_labels.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Audio settings: the equalizer, then the playback options.
///
/// The equalizer, the speed and the pitch shape the output; the sections under
/// them are kept in place so the page matches the design while they are built.
class AudioScreen extends ConsumerWidget {
  /// Creates the audio settings screen.
  const new({this.audioOutput, super.key});

  /// Output row built by the app layer, or null where the host has no route
  /// to show.
  final AudioOutputOption? audioOutput;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final audioOutput = this.audioOutput;

    return SettingsSubScreen(
      title: l10n.audioTitle,
      children: [
        const SizedBox(height: AppSpacing.sm),
        SettingsRow(
          icon: context.icons.equalizer,
          title: l10n.equalizerSection,
          subtitle: equalizerPresetName(l10n, settings.equalizerPreset),
          // Turning it off here is a plain bypass; the curve stays stored.
          trailing: SettingsSwitch(
            value: settings.equalizerEnabled,
            onChanged: (enabled) =>
                unawaited(notifier.setEqualizerEnabled(enabled)),
          ),
          onTap: () => context.push('/settings/audio/equalizer'),
        ),
        if (audioOutput != null)
          SettingsRow(
            icon: context.icons.speaker,
            title: l10n.audioOutputTitle,
            subtitle: audioOutput.subtitle,
            onTap: audioOutput.onTap,
          ),
        _RateSection(
          title: l10n.audioSpeedSection,
          description: l10n.audioSpeedHint,
          value: settings.playbackSpeed,
          onChanged: notifier.previewPlaybackSpeed,
          onChangeEnd: () => unawaited(notifier.persistPlaybackSpeed()),
        ),
        _RateSection(
          title: l10n.audioPitchSection,
          description: l10n.audioPitchDescription,
          value: settings.pitch,
          onChanged: notifier.previewPitch,
          onChangeEnd: () => unawaited(notifier.persistPitch()),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xl,
            AppSpacing.page,
            0,
          ),
          child: Text(
            l10n.audioPendingHint,
            style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
          ),
        ),
        _PendingSection(
          title: l10n.audioCrossfadeSection,
          description: l10n.audioCrossfadeDescription,
        ),
      ],
    );
  }
}

/// Audio output row handed in by the app layer.
///
/// Settings imports only the player domain, never its presentation, so the
/// app layer opens the output dialog and passes the row ready to render.
final class AudioOutputOption {
  /// Creates the row with its current [subtitle] and tap [onTap].
  const new({required this.subtitle, required this.onTap});

  /// Output in use, or the fallback while it is read.
  final String subtitle;

  /// Opens the output selector.
  final VoidCallback onTap;
}

/// Speed or pitch: a section header with the value, a caption and a slider.
class _RateSection extends StatelessWidget {
  const new({
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final String title;
  final String description;
  final double value;
  final ValueChanged<double> onChanged;
  final VoidCallback onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xl,
            AppSpacing.page,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: AppTextStyles.sectionHeader,
                ),
              ),
              Text(
                _rateLabel(value),
                style: AppTextStyles.label.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Text(
            description,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: accent,
              inactiveTrackColor: AppColors.outline,
              thumbColor: accent,
              overlayColor: accent.withValues(alpha: 0.16),
            ),
            child: Slider(
              value: value,
              min: PlaybackRate.min,
              max: PlaybackRate.max,
              // Steps of 0.05: fine enough to tune, coarse enough to land.
              divisions: 30,
              onChanged: onChanged,
              onChangeEnd: (_) => onChangeEnd(),
            ),
          ),
        ),
      ],
    );
  }

  /// [value] with one or two decimals and the multiplier sign.
  static String _rateLabel(double value) {
    final rounded = (value * 20).round() / 20;
    final text = rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(1)
        : rounded.toStringAsFixed(2);
    return '$text×';
  }
}

/// Playback option that is designed but not wired to the player yet.
class _PendingSection extends StatelessWidget {
  const new({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xl,
            AppSpacing.page,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: AppTextStyles.sectionHeader,
                ),
              ),
              Text(
                AppLocalizations.of(context).comingSoon,
                style: AppTextStyles.label.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Text(
            description,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

import 'dart:async';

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
/// Only the equalizer is wired to the player so far; the sections under it are
/// kept in place so the page matches the design while they are built.
class AudioScreen extends ConsumerWidget {
  /// Creates the audio settings screen.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);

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
            onChanged: (enabled) => unawaited(
              ref.read(settingsProvider.notifier).setEqualizerEnabled(enabled),
            ),
          ),
          onTap: () => context.push('/settings/audio/equalizer'),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            0,
          ),
          child: Text(
            l10n.audioPendingHint,
            style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
          ),
        ),
        _PendingSection(
          title: l10n.audioSpeedSection,
          description: l10n.audioSpeedHint,
        ),
        _PendingSection(
          title: l10n.audioPitchSection,
          description: l10n.audioPitchDescription,
        ),
        _PendingSection(
          title: l10n.audioEvenVolumeSection,
          description: l10n.audioEvenVolumeDescription,
        ),
        _PendingSection(
          title: l10n.audioCrossfadeSection,
          description: l10n.audioCrossfadeDescription,
        ),
        _PendingSection(
          title: l10n.audioNoGapsSection,
          description: l10n.audioNoGapsDescription,
        ),
        _PendingSection(
          title: l10n.audioFadeOnPauseSection,
          description: l10n.audioFadeOnPauseDescription,
        ),
        _PendingSection(
          title: l10n.audioPauseAtZeroVolumeSection,
          description: l10n.audioPauseAtZeroVolumeDescription,
        ),
        _PendingSection(
          title: l10n.audioShuffleSpreadsSection,
          description: l10n.audioShuffleSpreadsDescription,
        ),
      ],
    );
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
          child: Text(title.toUpperCase(), style: AppTextStyles.sectionHeader),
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

import 'dart:async';

import 'package:alloy/features/settings/domain/equalizer.dart';
import 'package:alloy/features/settings/presentation/settings_labels.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Equalizer: presets to start from, then one slider per band.
///
/// Picking a preset or a switch is stored straight away; a band drag moves the
/// curve with the finger and is stored on release. The app bridge pushes the
/// curve to the playback engine, so the sound follows without leaving the
/// screen.
class EqualizerScreen extends ConsumerWidget {
  /// Creates the equalizer screen.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return SettingsSubScreen(
      title: l10n.equalizerSection,
      children: [
        const SizedBox(height: AppSpacing.sm),
        SettingsToggleRow(
          title: l10n.equalizerEnabledTitle,
          subtitle: l10n.equalizerEnabledDescription,
          value: settings.equalizerEnabled,
          onChanged: (enabled) =>
              unawaited(notifier.setEqualizerEnabled(enabled)),
        ),
        SettingsSection(title: l10n.equalizerPresetsSection),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final preset in EqualizerPreset.values)
                AppChoiceChip(
                  label: equalizerPresetName(l10n, preset),
                  selected: settings.equalizerPreset == preset,
                  onTap: () => unawaited(notifier.setEqualizerPreset(preset)),
                ),
            ],
          ),
        ),
        _BandsHeader(
          title: l10n.equalizerBandsSection,
          resetLabel: l10n.equalizerReset,
          onReset: () => unawaited(notifier.resetEqualizer()),
        ),
        _Bands(
          gainsDb: settings.equalizerGainsDb,
          onChanged: notifier.previewEqualizerGain,
          onChangeEnd: () => unawaited(notifier.persistEqualizer()),
        ),
      ],
    );
  }
}

/// Title of the band section with the action that flattens the curve.
class _BandsHeader extends StatelessWidget {
  const new({
    required this.title,
    required this.resetLabel,
    required this.onReset,
  });

  final String title;
  final String resetLabel;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.md,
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
          TextButton(onPressed: onReset, child: Text(resetLabel)),
        ],
      ),
    );
  }
}

/// One vertical slider per band, under the gain it applies.
class _Bands extends StatelessWidget {
  const new({
    required this.gainsDb,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final List<double> gainsDb;
  final void Function(int index, double gainDb) onChanged;
  final VoidCallback onChangeEnd;

  @override
  Widget build(BuildContext context) {
    const frequencies = EqualizerBands.frequencies;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < frequencies.length; i++)
            _Band(
              frequencyHz: frequencies[i],
              gainDb: i < gainsDb.length ? gainsDb[i] : 0,
              onChanged: (gainDb) => onChanged(i, gainDb),
              onChangeEnd: onChangeEnd,
            ),
        ],
      ),
    );
  }
}

/// Gain, slider and frequency of one band.
class _Band extends StatelessWidget {
  const new({
    required this.frequencyHz,
    required this.gainDb,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final double frequencyHz;
  final double gainDb;
  final ValueChanged<double> onChanged;
  final VoidCallback onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Expanded(
      child: Column(
        children: [
          Text(
            _gainLabel(gainDb),
            style: AppTextStyles.label.copyWith(color: AppColors.textSecondary),
          ),
          SizedBox(
            height: AppSizing.equalizerBandSlider,
            child: RotatedBox(
              quarterTurns: 3,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 7,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 14,
                  ),
                  activeTrackColor: accent,
                  inactiveTrackColor: AppColors.outline,
                  thumbColor: accent,
                  overlayColor: accent.withValues(alpha: 0.16),
                ),
                child: Slider(
                  value: gainDb,
                  min: EqualizerBands.minGainDb,
                  max: EqualizerBands.maxGainDb,
                  // Half a decibel per step: fine enough to hear, coarse
                  // enough to land on a value with a finger.
                  divisions: 48,
                  onChanged: onChanged,
                  onChangeEnd: (_) => onChangeEnd(),
                ),
              ),
            ),
          ),
          Text(
            _frequencyLabel(frequencyHz),
            style: AppTextStyles.label.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  /// Gain with an explicit sign, so a cut reads as one.
  static String _gainLabel(double gainDb) {
    final step = (gainDb * 2).round();
    final text = step.isEven ? '${step ~/ 2}' : (step / 2).toStringAsFixed(1);
    return step > 0 ? '+$text' : text;
  }

  /// Short label of [frequencyHz], such as `400` or `2.4k`.
  static String _frequencyLabel(double frequencyHz) {
    if (frequencyHz < 1000) return '${frequencyHz.round()}';
    final kilohertz = frequencyHz / 1000;
    final text = kilohertz == kilohertz.roundToDouble()
        ? kilohertz.toStringAsFixed(0)
        : kilohertz.toStringAsFixed(1);
    return '${text}k';
  }
}

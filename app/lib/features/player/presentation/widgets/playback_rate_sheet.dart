import 'package:alloy/features/player/domain/playback_rate.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the playback rate sheet: the speed and the pitch of playback.
///
/// The values and the callbacks come from the caller, so the sheet can live in
/// the player feature while the stored settings stay in the settings feature.
Future<void> showPlaybackRateSheet(
  BuildContext context, {
  required double speed,
  required double pitch,
  required ValueChanged<double> onSpeedChanged,
  required VoidCallback onSpeedChangeEnd,
  required ValueChanged<double> onPitchChanged,
  required VoidCallback onPitchChangeEnd,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (context) => _PlaybackRateSheet(
      speed: speed,
      pitch: pitch,
      onSpeedChanged: onSpeedChanged,
      onSpeedChangeEnd: onSpeedChangeEnd,
      onPitchChanged: onPitchChanged,
      onPitchChangeEnd: onPitchChangeEnd,
    ),
  );
}

/// Speed and pitch sliders, shaped like the audio settings screen.
class _PlaybackRateSheet extends StatefulWidget {
  const new({
    required this.speed,
    required this.pitch,
    required this.onSpeedChanged,
    required this.onSpeedChangeEnd,
    required this.onPitchChanged,
    required this.onPitchChangeEnd,
  });

  final double speed;
  final double pitch;
  final ValueChanged<double> onSpeedChanged;
  final VoidCallback onSpeedChangeEnd;
  final ValueChanged<double> onPitchChanged;
  final VoidCallback onPitchChangeEnd;

  @override
  State<_PlaybackRateSheet> createState() => _PlaybackRateSheetState();
}

class _PlaybackRateSheetState extends State<_PlaybackRateSheet> {
  late double _speed = widget.speed;
  late double _pitch = widget.pitch;

  void _changeSpeed(double value) {
    setState(() => _speed = value);
    widget.onSpeedChanged(value);
  }

  void _changePitch(double value) {
    setState(() => _pitch = value);
    widget.onPitchChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Container(
                width: AppSizing.sheetHandleWidth,
                height: AppSizing.sheetHandleHeight,
                decoration: const BoxDecoration(
                  color: AppColors.outline,
                  borderRadius: AppRadii.pill,
                ),
              ),
            ),
            _RateSection(
              title: l10n.audioSpeedSection,
              description: l10n.audioSpeedHint,
              value: _speed,
              onChanged: _changeSpeed,
              onChangeEnd: widget.onSpeedChangeEnd,
            ),
            _RateSection(
              title: l10n.audioPitchSection,
              description: l10n.audioPitchDescription,
              value: _pitch,
              onChanged: _changePitch,
              onChangeEnd: widget.onPitchChangeEnd,
            ),
          ],
        ),
      ),
    );
  }
}

/// A section header with the value, a caption and a slider.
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

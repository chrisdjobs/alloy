import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// What the sleep timer sheet picked.
sealed class SleepTimerSelection {
  const new();
}

/// Stops playback after [duration].
final class SleepTimerAfter extends SleepTimerSelection {
  /// Creates a countdown of [duration].
  const new(this.duration);

  /// Time left before playback stops.
  final Duration duration;
}

/// Stops playback when the track on screen ends.
final class SleepTimerAtTrackEnd extends SleepTimerSelection {
  /// Creates the end-of-track choice.
  const new();
}

/// Preset durations offered as chips, in minutes.
const _presetMinutes = [15, 30, 45, 60, 90];

/// Shortest custom duration, in minutes.
const _customMinMinutes = 1;

/// Longest custom duration, in minutes.
const _customMaxMinutes = 120;

/// Custom duration picked before the user moves the slider, in minutes.
const _customStartMinutes = 20;

/// Shows the sleep timer sheet.
///
/// Returns null when the user dismisses it without picking a time.
Future<SleepTimerSelection?> showSleepTimerSheet(BuildContext context) {
  return showModalBottomSheet<SleepTimerSelection>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (context) => const _SleepTimerSheet(),
  );
}

/// Presets, the end-of-track choice and a custom duration.
class _SleepTimerSheet extends StatefulWidget {
  const new();

  @override
  State<_SleepTimerSheet> createState() => _SleepTimerSheetState();
}

class _SleepTimerSheetState extends State<_SleepTimerSheet> {
  int _customMinutes = _customStartMinutes;

  void _close(SleepTimerSelection selection) {
    Navigator.of(context).pop(selection);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.lg,
                AppSpacing.page,
                AppSpacing.md,
              ),
              child: Text(l10n.sleepTimer, style: AppTextStyles.title),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final minutes in _presetMinutes)
                    _PresetChip(
                      label: l10n.sleepTimerMinutes(minutes),
                      onTap: () =>
                          _close(SleepTimerAfter(Duration(minutes: minutes))),
                    ),
                  _PresetChip(
                    label: l10n.sleepTimerEndOfTrack,
                    onTap: () => _close(const SleepTimerAtTrackEnd()),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.xl,
                AppSpacing.page,
                AppSpacing.xs,
              ),
              child: Text(
                l10n.sleepTimerCustom,
                style: AppTextStyles.trackTitle.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.md,
                right: AppSpacing.page,
              ),
              child: Row(
                children: [
                  Expanded(child: _customSlider(context)),
                  const SizedBox(width: AppSpacing.md),
                  FilledButton(
                    onPressed: () => _close(
                      SleepTimerAfter(Duration(minutes: _customMinutes)),
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, AppSizing.iconButton),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(l10n.sleepTimerMinutes(_customMinutes)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _customSlider(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 3,
        activeTrackColor: accent,
        inactiveTrackColor: AppColors.outline,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: 0.16),
      ),
      child: Slider(
        value: _customMinutes.toDouble(),
        min: _customMinMinutes.toDouble(),
        max: _customMaxMinutes.toDouble(),
        divisions: _customMaxMinutes - _customMinMinutes,
        onChanged: (value) => setState(() => _customMinutes = value.round()),
      ),
    );
  }
}

/// One tappable duration such as "30 min" or "At the end of this track".
class _PresetChip extends StatelessWidget {
  const new({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceHigh,
      borderRadius: AppRadii.card,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.card,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Text(
            label,
            style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

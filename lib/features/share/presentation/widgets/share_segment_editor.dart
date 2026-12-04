import 'dart:math' as math;

import 'package:alloy/core/utils/duration_format.dart';
import 'package:alloy/features/share/domain/share_config.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:material_ui/material_ui.dart';

/// Time stretch of the audio that travels with the card.
///
/// The presets set the length from the current start; the arrows move one end
/// by a second. The waveform shows which part of the whole track is chosen.
class ShareSegmentEditor extends StatelessWidget {
  /// Creates the editor.
  const new({
    required this.trackId,
    required this.duration,
    required this.config,
    required this.onCap,
    required this.onShiftStart,
    required this.onShiftEnd,
    super.key,
  });

  /// Track whose waveform is drawn; seeds the bar heights.
  final String trackId;

  /// Full length of the track.
  final Duration duration;

  /// Chosen range and preset cap.
  final ShareConfig config;

  /// Picked a new length preset.
  final ValueChanged<Duration> onCap;

  /// Moved the start by the given number of seconds.
  final ValueChanged<int> onShiftStart;

  /// Moved the end by the given number of seconds.
  final ValueChanged<int> onShiftEnd;

  /// Presets offered under the waveform.
  static const List<int> presets = [10, 15, 30];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final selectedCap = config.segmentCap.inSeconds;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final seconds in presets)
              AppChoiceChip(
                label: l10n.shareSeconds(seconds),
                selected: selectedCap == seconds,
                onTap: () => onCap(Duration(seconds: seconds)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: AppSizing.waveformHeight,
          child: CustomPaint(
            painter: _WaveformPainter(
              seed: trackId.hashCode,
              duration: duration,
              start: config.start,
              end: config.end,
              accent: accent,
            ),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _SegmentEnd(
                label: l10n.shareStarts,
                time: config.start,
                earlier: l10n.shareEarlier,
                later: l10n.shareLater,
                onShift: onShiftStart,
              ),
            ),
            Expanded(
              child: _SegmentEnd(
                label: l10n.shareEnds,
                time: config.end,
                earlier: l10n.shareEarlier,
                later: l10n.shareLater,
                onShift: onShiftEnd,
              ),
            ),
          ],
        ),
        Text(
          l10n.shareSegmentSummary(
            config.length.inSeconds,
            config.segmentCap.inSeconds,
          ),
          style: AppTextStyles.trackArtist.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// Label, time and the two one-second buttons of one segment end.
class _SegmentEnd extends StatelessWidget {
  const new({
    required this.label,
    required this.time,
    required this.earlier,
    required this.later,
    required this.onShift,
  });

  final String label;
  final Duration time;
  final String earlier;
  final String later;
  final ValueChanged<int> onShift;

  @override
  Widget build(BuildContext context) {
    final icons = context.icons;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.label.copyWith(color: AppColors.textSecondary),
        ),
        Row(
          children: [
            Text(
              formatTrackDuration(time),
              style: AppTextStyles.playerMeta.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            IconButton(
              onPressed: () => onShift(-1),
              tooltip: earlier,
              visualDensity: VisualDensity.compact,
              icon: Icon(icons.back, size: AppSizing.chipIcon),
            ),
            IconButton(
              onPressed: () => onShift(1),
              tooltip: later,
              visualDensity: VisualDensity.compact,
              icon: Icon(icons.forward, size: AppSizing.chipIcon),
            ),
          ],
        ),
      ],
    );
  }
}

/// Whole-track waveform with the chosen stretch drawn in the accent.
class _WaveformPainter extends CustomPainter {
  const new({
    required this.seed,
    required this.duration,
    required this.start,
    required this.end,
    required this.accent,
  });

  final int seed;
  final Duration duration;
  final Duration start;
  final Duration end;
  final Color accent;

  static const double _barWidth = AppSizing.waveformBarWidth;
  static const double _barGap = AppSizing.waveformBarGap;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final track = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.drawRRect(track, Paint()..color = AppColors.surfaceHigh);

    final total = duration.inMilliseconds;
    if (total <= 0 || size.width <= 0) return;

    final random = math.Random(seed);
    const step = _barWidth + _barGap;
    final count = math.max(1, (size.width / step).floor());
    final paint = Paint();
    for (var index = 0; index < count; index++) {
      final height = size.height * (0.18 + random.nextDouble() * 0.62);
      final left = index * step + (step - _barWidth) / 2;
      final middle = (index + 0.5) / count * total;
      final selected =
          middle >= start.inMilliseconds && middle < end.inMilliseconds;
      paint.color = selected ? accent : AppColors.outline;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, (size.height - height) / 2, _barWidth, height),
          const Radius.circular(_barWidth / 2),
        ),
        paint,
      );
    }

    final from = size.width * start.inMilliseconds / total;
    final to = size.width * end.inMilliseconds / total;
    if (to - from > 2) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(from, 0, to, size.height),
          radius,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = accent,
      );
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter oldDelegate) {
    return oldDelegate.seed != seed ||
        oldDelegate.duration != duration ||
        oldDelegate.start != start ||
        oldDelegate.end != end ||
        oldDelegate.accent != accent;
  }
}

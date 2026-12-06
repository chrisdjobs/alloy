import 'dart:math' as math;

import 'package:alloy/core/utils/duration_format.dart';
import 'package:alloy/features/share/domain/share_config.dart';
import 'package:alloy/features/share/presentation/share_session.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:material_ui/material_ui.dart';

/// Time stretch of the audio that travels with the card.
///
/// The presets set the length from the current start, the arrows move one end
/// by a second and the waveform can be dragged: the selection moves when
/// grabbed by its middle and is trimmed when grabbed by an end. The stretch is
/// never shorter than a second nor longer than the chosen preset.
class ShareSegmentEditor extends StatelessWidget {
  /// Creates the editor.
  const new({
    required this.trackId,
    required this.duration,
    required this.config,
    required this.previewing,
    required this.canPreview,
    required this.onPreview,
    required this.onCap,
    required this.onStart,
    required this.onEnd,
    required this.onMove,
    super.key,
  });

  /// Track whose waveform is drawn; seeds the bar heights.
  final String trackId;

  /// Full length of the track.
  final Duration duration;

  /// Chosen range and preset cap.
  final ShareConfig config;

  /// Whether the stretch is sounding right now.
  final bool previewing;

  /// Whether playback can sound the stretch.
  final bool canPreview;

  /// Plays or stops the preview of the stretch.
  final VoidCallback onPreview;

  /// Picked a new length preset.
  final ValueChanged<Duration> onCap;

  /// Moved the start to the given time.
  final ValueChanged<Duration> onStart;

  /// Moved the end to the given time.
  final ValueChanged<Duration> onEnd;

  /// Moved the whole stretch so it starts at the given time.
  final ValueChanged<Duration> onMove;

  /// Presets offered under the waveform.
  static const List<int> presets = [10, 15, 30];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final icons = context.icons;
    final selectedCap = config.segmentCap.inSeconds;
    final length = config.length;
    final atMin = length <= ShareSession.minSegment;
    final atCap = length >= config.segmentCap;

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
        _SegmentWaveform(
          seed: trackId.hashCode,
          duration: duration,
          start: config.start,
          end: config.end,
          accent: accent,
          onStart: onStart,
          onEnd: onEnd,
          onMove: onMove,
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
                canEarlier: config.start > Duration.zero && !atCap,
                canLater: !atMin,
                onShift: (seconds) =>
                    onStart(config.start + Duration(seconds: seconds)),
              ),
            ),
            Expanded(
              child: _SegmentEnd(
                label: l10n.shareEnds,
                time: config.end,
                earlier: l10n.shareEarlier,
                later: l10n.shareLater,
                canEarlier: !atMin,
                canLater: !atCap && config.end < duration,
                onShift: (seconds) =>
                    onEnd(config.end + Duration(seconds: seconds)),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.shareSegmentSummary(length.inSeconds, selectedCap),
                style: AppTextStyles.trackArtist.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            if (canPreview)
              TextButton.icon(
                onPressed: onPreview,
                icon: Icon(
                  previewing ? icons.stop : icons.play,
                  size: AppSizing.chipIcon,
                ),
                label: Text(
                  previewing ? l10n.shareStopPreview : l10n.sharePreview,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.shareSegmentHint,
          style: AppTextStyles.trackArtist.copyWith(color: AppColors.textMuted),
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
    required this.canEarlier,
    required this.canLater,
    required this.onShift,
  });

  final String label;
  final Duration time;
  final String earlier;
  final String later;
  final bool canEarlier;
  final bool canLater;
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
              onPressed: canEarlier ? () => onShift(-1) : null,
              tooltip: earlier,
              visualDensity: VisualDensity.compact,
              icon: Icon(icons.back, size: AppSizing.chipIcon),
            ),
            IconButton(
              onPressed: canLater ? () => onShift(1) : null,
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

/// Whole-track waveform whose selection can be moved and trimmed.
class _SegmentWaveform extends StatefulWidget {
  const new({
    required this.seed,
    required this.duration,
    required this.start,
    required this.end,
    required this.accent,
    required this.onStart,
    required this.onEnd,
    required this.onMove,
  });

  final int seed;
  final Duration duration;
  final Duration start;
  final Duration end;
  final Color accent;
  final ValueChanged<Duration> onStart;
  final ValueChanged<Duration> onEnd;
  final ValueChanged<Duration> onMove;

  @override
  State<_SegmentWaveform> createState() => _SegmentWaveformState();
}

enum _DragMode { move, start, end }

class _SegmentWaveformState extends State<_SegmentWaveform> {
  static const double _handleHit = 28;

  _DragMode? _mode;
  double _grab = 0;
  double _width = 0;

  double _x(Duration time) {
    final total = widget.duration.inMilliseconds;
    if (total <= 0) return 0;
    return _width * time.inMilliseconds / total;
  }

  Duration _time(double x) {
    final total = widget.duration.inMilliseconds;
    if (total <= 0 || _width <= 0) return Duration.zero;
    final clamped = x.clamp(0.0, _width);
    return Duration(milliseconds: (total * clamped / _width).round());
  }

  void _onDragDown(DragDownDetails details) {
    final x = details.localPosition.dx;
    final left = _x(widget.start);
    final right = _x(widget.end);
    final span = right - left;
    // The middle of a short stretch must stay draggable: an end only takes
    // over the outer quarter of the selection.
    final edge = math.min(_handleHit, span / 4);
    if ((x - left).abs() <= edge) {
      _mode = _DragMode.start;
    } else if ((x - right).abs() <= edge) {
      _mode = _DragMode.end;
    } else {
      _mode = _DragMode.move;
      _grab = x >= left && x <= right ? x - left : span / 2;
    }
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final x = details.localPosition.dx;
    switch (_mode) {
      case _DragMode.move:
        widget.onMove(_time(x - _grab));
      case _DragMode.start:
        widget.onStart(_time(x));
      case _DragMode.end:
        widget.onEnd(_time(x));
      case null:
        break;
    }
  }

  void _endDrag() => _mode = null;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragDown: _onDragDown,
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: (_) => _endDrag(),
          onHorizontalDragCancel: _endDrag,
          onTapUp: (details) => widget.onMove(_time(details.localPosition.dx)),
          child: SizedBox(
            height: AppSizing.waveformHeight,
            child: CustomPaint(
              painter: _WaveformPainter(
                seed: widget.seed,
                duration: widget.duration,
                start: widget.start,
                end: widget.end,
                accent: widget.accent,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        );
      },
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
  static const double _handleWidth = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final track = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.drawRRect(track, Paint()..color = AppColors.surfaceHigh);

    final total = duration.inMilliseconds;
    if (total <= 0 || size.width <= 0) return;

    final from = size.width * start.inMilliseconds / total;
    final to = size.width * end.inMilliseconds / total;
    final hasSelection = to - from > 2;

    // Rectangular band under the bars: the stretch reads as a range inside
    // the seek bar, not as a pill floating on top of it.
    if (hasSelection) {
      canvas.drawRect(
        Rect.fromLTRB(from, 0, to, size.height),
        Paint()..color = accent.withValues(alpha: 0.16),
      );
    }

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

    if (!hasSelection) return;

    // Square end handles; rounded caps made the selection look like a bubble.
    final handle = Paint()..color = accent;
    canvas
      ..drawRect(Rect.fromLTWH(from, 0, _handleWidth, size.height), handle)
      ..drawRect(
        Rect.fromLTWH(to - _handleWidth, 0, _handleWidth, size.height),
        handle,
      );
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

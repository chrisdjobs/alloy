import 'dart:math' as math;

import 'package:alloy/shared/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Waveform seek bar.
///
/// Paints the [peaks] of the loaded track; while they are missing (not decoded
/// yet, or a source that cannot be analysed) it draws a plain progress line.
/// The bars sprout out of that line once the peaks arrive and sink back into
/// it when the next track has none yet, so the decode never swaps the shape in
/// one frame.
/// A drag previews the new position locally and seeks once the finger is
/// lifted, so the 200 ms position stream never fights the gesture.
class SeekBar extends StatefulWidget {
  /// Creates a bar showing [position] inside [duration].
  const new({
    required this.position,
    required this.duration,
    required this.onSeek,
    this.peaks,
    this.playedColor,
    super.key,
  });

  /// Current playback position.
  final Duration position;

  /// Length of the current track; null disables seeking.
  final Duration? duration;

  /// Called once when the user picks a position.
  final ValueChanged<Duration> onSeek;

  /// Normalized peaks of the track; null draws the plain progress line.
  final List<double>? peaks;

  /// Color of the played bars; null uses the theme accent.
  final Color? playedColor;

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> with SingleTickerProviderStateMixin {
  /// Fraction shown while dragging, before the seek is committed.
  double? _preview;

  /// 0 shows only the plain line, 1 only the waveform.
  late final AnimationController _morph;
  late final CurvedAnimation _morphCurve;

  /// Peaks still painted while the bars shrink back into the line.
  List<double>? _lastPeaks;

  bool get _hasPeaks => widget.peaks?.isNotEmpty ?? false;

  @override
  void initState() {
    super.initState();
    _lastPeaks = widget.peaks;
    _morph = AnimationController(
      vsync: this,
      duration: AppDurations.waveformMorph,
      // A cached waveform is already there when the panel opens: draw it at
      // rest instead of growing it under the opening animation.
      value: _hasPeaks ? 1 : 0,
    );
    _morphCurve = CurvedAnimation(
      parent: _morph,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void didUpdateWidget(SeekBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_hasPeaks) {
      _lastPeaks = widget.peaks;
      _morph.forward();
    } else {
      _morph.reverse();
    }
  }

  @override
  void dispose() {
    _morphCurve.dispose();
    _morph.dispose();
    super.dispose();
  }

  double _fraction(Duration? duration) {
    final total = duration?.inMilliseconds ?? 0;
    if (total <= 0) return 0;
    return (widget.position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  void _previewAt(double dx, double width) {
    if (widget.duration == null || width <= 0) return;
    setState(() => _preview = (dx / width).clamp(0.0, 1.0));
  }

  void _commit(double width) {
    final preview = _preview;
    setState(() => _preview = null);
    final duration = widget.duration;
    if (duration == null || preview == null) return;
    widget.onSeek(duration * preview);
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.playedColor ?? Theme.of(context).colorScheme.primary;
    final fraction = _preview ?? _fraction(widget.duration);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final duration = widget.duration;

        return Semantics(
          slider: true,
          value: '${(fraction * 100).round()}%',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: duration == null
                ? null
                : (details) => widget.onSeek(
                    duration *
                        (details.localPosition.dx / width).clamp(0.0, 1.0),
                  ),
            onHorizontalDragStart: (details) =>
                _previewAt(details.localPosition.dx, width),
            onHorizontalDragUpdate: (details) =>
                _previewAt(details.localPosition.dx, width),
            onHorizontalDragEnd: (_) => _commit(width),
            onHorizontalDragCancel: () => setState(() => _preview = null),
            child: AnimatedBuilder(
              animation: _morphCurve,
              builder: (context, _) => CustomPaint(
                size: Size(width, AppSizing.waveformHeight),
                painter: _WaveformPainter(
                  fraction: fraction,
                  peaks: widget.peaks ?? _lastPeaks,
                  morph: _morphCurve.value,
                  playedColor: accent,
                  remainingColor: AppColors.textMuted,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  const new({
    required this.fraction,
    required this.peaks,
    required this.morph,
    required this.playedColor,
    required this.remainingColor,
  });

  final double fraction;
  final List<double>? peaks;

  /// How far the bars have grown out of the line: 0 line only, 1 bars only.
  final double morph;
  final Color playedColor;
  final Color remainingColor;

  @override
  void paint(Canvas canvas, Size size) {
    final peaks = this.peaks;
    if (peaks != null && peaks.isNotEmpty && morph > 0) {
      _paintBars(canvas, size, peaks);
    }
    if (morph < 1) _paintProgressLine(canvas, size);
  }

  /// Plain slider: one line at rest, filled with the accent up to [fraction].
  ///
  /// It fades out while the bars grow, so both shapes cross-fade instead of
  /// replacing each other.
  void _paintProgressLine(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    final alpha = 1 - morph;
    final paint = Paint()
      ..strokeWidth = AppSizing.seekBarLineHeight
      ..strokeCap = StrokeCap.round
      ..color = remainingColor.withValues(alpha: alpha);
    canvas.drawLine(Offset(0, centerY), Offset(size.width, centerY), paint);

    final playedUntil = size.width * fraction;
    if (playedUntil <= 0) return;
    paint.color = playedColor.withValues(alpha: alpha);
    canvas.drawLine(Offset(0, centerY), Offset(playedUntil, centerY), paint);
  }

  void _paintBars(Canvas canvas, Size size, List<double> peaks) {
    const barWidth = AppSizing.waveformBarWidth;
    const step = barWidth + AppSizing.waveformBarGap;
    final count = (size.width / step).floor();
    if (count <= 0) return;

    // Center the bars so a partial bar never leaves a ragged right gutter.
    final firstX = (size.width - (count * step - AppSizing.waveformBarGap)) / 2;
    final centerY = size.height / 2;
    final playedUntil = size.width * fraction;
    final paint = Paint()
      ..strokeWidth = barWidth
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < count; i++) {
      final x = firstX + i * step + barWidth / 2;
      final index = (i * peaks.length / count).floor().clamp(
        0,
        peaks.length - 1,
      );
      final envelope = math.max(peaks[index], _minBarFraction);
      // Growing around the center makes the bars look like they rise from the
      // line they are replacing.
      final halfHeight = size.height * envelope * morph / 2;
      paint.color = x <= playedUntil ? playedColor : remainingColor;
      canvas.drawLine(
        Offset(x, centerY - halfHeight),
        Offset(x, centerY + halfHeight),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.peaks != peaks ||
        oldDelegate.morph != morph ||
        oldDelegate.playedColor != playedColor ||
        oldDelegate.remainingColor != remainingColor;
  }
}

/// Floor of one bar, so silent stretches keep a visible baseline.
const _minBarFraction = 0.05;

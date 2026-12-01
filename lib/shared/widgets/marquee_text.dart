import 'package:alloy/shared/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// One-line text that scrolls sideways in a seamless loop when it does not fit.
///
/// When the text fits the available width it is drawn as a plain static line.
/// When it overflows, copies of the text are laid out in a row and the row
/// slides left at a constant speed: the end of one title is followed by the
/// start of the next, so the motion is seamless. Each time a title's start
/// reaches the initial point the row holds for [AppDurations.marqueeHold] and
/// then scrolls again. The loop only runs while [isPlaying] is true; a paused
/// track keeps the text at its beginning.
class MarqueeText extends StatefulWidget {
  /// Creates the marquee.
  const new({
    required this.text,
    required this.style,
    this.isPlaying = true,
    super.key,
  });

  /// The text to show. A long title scrolls; a short one stays still.
  final String text;

  /// Text style used both to measure and to paint.
  final TextStyle style;

  /// Whether the loop may run. Paused playback freezes the text at the start.
  final bool isPlaying;

  /// Constant scroll speed in logical pixels per second.
  ///
  /// A fixed speed keeps the motion gentle and makes longer titles take
  /// proportionally longer, so the whole title is always readable.
  static const double _scrollSpeed = 30;

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText>
    with SingleTickerProviderStateMixin {
  /// Drives the loop; its value runs 0 -> 1 over [_totalPeriod] and repeats.
  late final AnimationController _controller;

  /// Distance the row travels in one loop: one title plus the gap after it.
  double _loopDistance = 0;

  /// Time the slide itself takes (the hold is added on top).
  Duration _scrollDuration = Duration.zero;

  /// Hold plus slide: the full length of one loop.
  Duration _totalPeriod = AppDurations.marqueeHold;

  /// Whether the current text overflows the available width.
  var _overflow = false;

  /// Last `isPlaying` the controller was synced for.
  var _appliedPlaying = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          textDirection: Directionality.of(context),
          maxLines: 1,
        )..layout();
        final textWidth = painter.width;
        final textHeight = painter.height;
        painter.dispose();

        final overflow = maxWidth.isFinite && textWidth > maxWidth;
        _syncMetrics(
          textWidth: textWidth,
          boxWidth: maxWidth,
          overflow: overflow,
        );

        if (!overflow) {
          return Text(
            widget.text,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.clip,
            style: widget.style,
          );
        }

        // Enough copies to cover the box even at the end of the slide, plus a
        // couple of spares so the reset is always off-screen.
        final copies = (maxWidth / _loopDistance).ceil() + 2;
        final row = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < copies; i++) ...[
              Text(
                widget.text,
                maxLines: 1,
                softWrap: false,
                style: widget.style,
              ),
              const SizedBox(width: AppSpacing.lg),
            ],
          ],
        );

        return SizedBox(
          width: maxWidth,
          height: textHeight,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: 0,
              maxWidth: double.infinity,
              minHeight: 0,
              maxHeight: double.infinity,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) => Transform.translate(
                  offset: Offset(_currentOffset(), 0),
                  child: child,
                ),
                child: row,
              ),
            ),
          ),
        );
      },
    );
  }

  /// Stores the latest measurements and (re)starts the loop when they change.
  ///
  /// Called from `build`, so it never touches the controller directly: it only
  /// records the values and schedules the sync for the end of the frame.
  void _syncMetrics({
    required double textWidth,
    required double boxWidth,
    required bool overflow,
  }) {
    final distance = overflow ? textWidth + AppSpacing.lg : 0.0;
    final slide = distance <= 0
        ? Duration.zero
        : Duration(
            milliseconds: (distance / MarqueeText._scrollSpeed * 1000).round(),
          );
    final total = AppDurations.marqueeHold + slide;

    final changed =
        overflow != _overflow ||
        distance != _loopDistance ||
        total != _totalPeriod ||
        widget.isPlaying != _appliedPlaying;

    _overflow = overflow;
    _loopDistance = distance;
    _scrollDuration = slide;
    _totalPeriod = total;

    if (!changed) return;
    _appliedPlaying = widget.isPlaying;
    WidgetsBinding.instance.addPostFrameCallback((_) => _apply());
  }

  /// Starts or stops the loop to match the latest measurements.
  void _apply() {
    if (!mounted) return;
    if (!_overflow || !widget.isPlaying) {
      _controller
        ..stop()
        ..value = 0;
      return;
    }
    _controller
      ..value = 0
      ..duration = _totalPeriod
      ..repeat();
  }

  /// Horizontal offset for the current loop position.
  double _currentOffset() {
    if (!_overflow) return 0;
    final totalMicros = _totalPeriod.inMicroseconds;
    if (totalMicros <= 0) return 0;
    final elapsed = (_controller.value * totalMicros).round();
    final hold = AppDurations.marqueeHold.inMicroseconds;
    if (elapsed <= hold) return 0;
    final slideMicros = _scrollDuration.inMicroseconds;
    if (slideMicros <= 0) return 0;
    final progress = ((elapsed - hold) / slideMicros).clamp(0.0, 1.0);
    return -progress * _loopDistance;
  }
}

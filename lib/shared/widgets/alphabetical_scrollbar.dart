import 'dart:async';
import 'dart:math' as math;

import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Minimum length the Material scrollbar gives its thumb.
const double _kMinThumbLength = 48;

/// Side of the square badge riding on the thumb.
const double _badgeSize = 40;

/// How long the badge stays after the last scroll update.
const Duration _badgeHold = Duration(milliseconds: 800);

/// A [Scrollbar] that keeps a floating letter badge next to its thumb.
///
/// The scrollbar itself follows the platform defaults: hidden until the user
/// scrolls, draggable at any time. While the thumb is on screen a small badge
/// shows the initial of the item under it, so long lists can be scanned by
/// letter.
///
/// Tracks are addressed through [items] and [initialOf]: the initial of the
/// item at the thumb's scroll fraction is looked up on every frame.
final class AlphabeticalScrollbar<T> extends StatefulWidget {
  /// Creates the scrollbar.
  const new({
    required this.controller,
    required this.items,
    required this.initialOf,
    required this.child,
    super.key,
  });

  /// Controller of the scrollable wrapped by [child].
  final ScrollController controller;

  /// Ordered items backing the list, used to resolve the badge letter.
  final List<T> items;

  /// Initial to show for an item; one character, case-insensitive.
  final String Function(T item) initialOf;

  /// The scrollable to wrap.
  final Widget child;

  @override
  State<AlphabeticalScrollbar<T>> createState() =>
      _AlphabeticalScrollbarState<T>();
}

class _AlphabeticalScrollbarState<T> extends State<AlphabeticalScrollbar<T>> {
  Timer? _hideTimer;

  /// Whether the badge is on screen; it only shows while the thumb does.
  bool _visible = false;

  /// Letter currently drawn, kept between frames to avoid needless rebuilds.
  String? _letter;

  /// Distance from the top of the viewport to the badge, following the thumb.
  double _badgeTop = 0;

  /// Letter of the item at the top of the viewport.
  ///
  /// Uniform rows make item count proportional to scroll length, so the pixel
  /// offset can be mapped straight to an index.
  String _letterAt(ScrollMetrics metrics) {
    final items = widget.items;
    if (items.isEmpty) return '#';

    final contentExtent =
        metrics.maxScrollExtent -
        metrics.minScrollExtent +
        metrics.viewportDimension;
    if (contentExtent <= 0) return _initialOf(items.first);

    final offset = (metrics.pixels - metrics.minScrollExtent).clamp(
      0.0,
      contentExtent,
    );
    final index = (offset * items.length / contentExtent).floor().clamp(
      0,
      items.length - 1,
    );
    return _initialOf(items[index]);
  }

  /// Top of the badge, centred on the thumb Material would paint.
  ///
  /// Mirrors the thumb geometry in `ScrollbarPainter` so the badge rides the
  /// thumb instead of sitting still.
  double _badgeTopFor(ScrollMetrics metrics) {
    final viewport = metrics.viewportDimension;
    final contentExtent =
        metrics.maxScrollExtent - metrics.minScrollExtent + viewport;
    final span = metrics.maxScrollExtent - metrics.minScrollExtent;
    if (viewport <= 0 || span <= 0) return 0;

    final fractionVisible = (viewport / contentExtent).clamp(0.0, 1.0);
    final thumbExtent = math.max(
      math.min(_kMinThumbLength, viewport),
      viewport * fractionVisible,
    );
    final fractionPast = ((metrics.pixels - metrics.minScrollExtent) / span)
        .clamp(0.0, 1.0);
    final thumbTravel = viewport - thumbExtent;
    return fractionPast * thumbTravel + (thumbExtent - _badgeSize) / 2;
  }

  void _onScroll(ScrollNotification notification) {
    final metrics = notification.metrics;
    if (metrics.axis != Axis.vertical || !metrics.hasContentDimensions) return;
    if (metrics.maxScrollExtent <= metrics.minScrollExtent) return;

    final letter = _letterAt(metrics);
    final top = _badgeTopFor(metrics);

    _hideTimer?.cancel();
    setState(() {
      _letter = letter;
      _badgeTop = top;
      _visible = true;
    });

    _hideTimer = Timer(_badgeHold, () {
      if (!mounted) return;
      setState(() => _visible = false);
    });
  }

  String _initialOf(T item) => _normalizeInitial(widget.initialOf(item));

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: widget.controller,
      thumbVisibility: false,
      interactive: true,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          _onScroll(notification);
          return false;
        },
        child: Stack(
          children: [
            widget.child,
            if (_visible && _letter != null)
              Positioned(
                top: _badgeTop,
                right: AppSpacing.md,
                child: IgnorePointer(child: _LetterBadge(letter: _letter!)),
              ),
          ],
        ),
      ),
    );
  }
}

/// First character of [text] as the badge letter.
///
/// Only the leading character counts: a letter becomes itself (uppercased) and
/// anything else (digit, symbol, empty) becomes `#`. Looking past the first
/// character would turn `#1 (Intro)` into `I` and `90210` into `N`.
String _normalizeInitial(String text) {
  final trimmed = text.trimLeft();
  if (trimmed.isEmpty) return '#';

  final letter = trimmed.substring(0, 1).toUpperCase();
  return RegExp('[A-Z]').hasMatch(letter) ? letter : '#';
}

/// Rounded badge drawn beside the scrollbar thumb.
final class _LetterBadge extends StatelessWidget {
  const new({required this.letter});

  final String letter;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _badgeSize,
      height: _badgeSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: AppRadii.pill,
        border: Border.all(color: AppColors.outline),
      ),
      child: Text(
        letter,
        style: AppTextStyles.title.copyWith(color: AppColors.textPrimary),
      ),
    );
  }
}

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

/// Letter and top offset of the badge while it is on screen.
typedef _BadgeState = ({String letter, double top});

class _AlphabeticalScrollbarState<T> extends State<AlphabeticalScrollbar<T>> {
  Timer? _hideTimer;

  /// Badge drawn over the list; null while it is hidden.
  ///
  /// Kept outside `setState` on purpose: scroll updates arrive on every frame,
  /// and rebuilding this widget would rebuild the [Scrollbar] around it too.
  /// Only the badge listens, so scrolling never touches the wrapped list.
  final _badge = ValueNotifier<_BadgeState?>(null);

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

    _badge.value = (letter: _letterAt(metrics), top: _badgeTopFor(metrics));

    _hideTimer?.cancel();
    _hideTimer = Timer(_badgeHold, () {
      if (!mounted) return;
      _badge.value = null;
    });
  }

  String _initialOf(T item) => _normalizeInitial(widget.initialOf(item));

  @override
  void dispose() {
    _hideTimer?.cancel();
    _badge.dispose();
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
            Positioned.fill(
              child: IgnorePointer(
                child: ValueListenableBuilder<_BadgeState?>(
                  valueListenable: _badge,
                  builder: (context, badge, _) {
                    if (badge == null) return const SizedBox.shrink();
                    return Stack(
                      children: [
                        Positioned(
                          top: badge.top,
                          right: AppSpacing.md,
                          child: _LetterBadge(letter: badge.letter),
                        ),
                      ],
                    );
                  },
                ),
              ),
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
  final unit = letter.codeUnitAt(0);
  return unit >= _upperA && unit <= _upperZ ? letter : '#';
}

/// Code units of `A` and `Z`; checked on every scroll frame, so the check
/// avoids compiling a regular expression each time.
const _upperA = 0x41;
const _upperZ = 0x5A;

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

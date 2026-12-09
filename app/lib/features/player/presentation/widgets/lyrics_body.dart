import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/presentation/lyrics_notifier.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, RenderBox, ScrollDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Fraction of the lyrics viewport the active line is kept at.
const double _activeLineAlignment = 0.42;

/// Height of the fade at each open edge, as a fraction of the viewport.
const double _edgeFade = 0.14;

/// Body that shows the lyrics of the current track.
///
/// Time-synced lyrics follow playback line by line and give way as soon as the
/// listener scrolls by hand; plain lyrics are shown as they were stored. The
/// empty state offers the ways to add lyrics later.
class LyricsBody extends ConsumerWidget {
  /// Creates the body for [track].
  const new({required this.track, required this.accent, super.key});

  /// Track whose lyrics are shown.
  final Track track;

  ///Color for the marked lyric
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(lyricsSessionProvider(track));
    final translate = ref.watch(
      lyricsPreferencesProvider.select((preferences) => preferences.translate),
    );
    final lyrics = session.lyrics;
    void retry() =>
        unawaited(ref.read(lyricsSessionProvider(track).notifier).retry());

    final Widget body;
    if (lyrics == null || lyrics.isEmpty) {
      body = _emptyBody(context, session, retry);
    } else if (lyrics.hasSynced) {
      body = _SyncedLyrics(
        trackId: track.id,
        lines: lyrics.synced,
        currentLine: session.currentLine,
        translate: translate,
        accent: accent,
        translating: translate && session.translating,
        error: translate ? session.error : null,
        onRetry: translate && session.error != null
            ? () => unawaited(
                ref
                    .read(lyricsSessionProvider(track).notifier)
                    .retryTranslation(),
              )
            : null,
        onLineTap: (line) =>
            unawaited(ref.read(playerProvider.notifier).seek(line.start)),
      );
    } else {
      body = _PlainLyrics(
        text: lyrics.plain,
        translate: translate,
        translation: lyrics.plainTranslation,
        translating: translate && session.translating,
        error: translate ? session.error : null,
        onRetry: translate && session.error != null
            ? () => unawaited(
                ref
                    .read(lyricsSessionProvider(track).notifier)
                    .retryTranslation(),
              )
            : null,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: body,
    );
  }

  Widget _emptyBody(
    BuildContext context,
    LyricsSessionState session,
    VoidCallback onRetry,
  ) {
    if (session.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = session.error;
    return error == null
        ? _NoLyricsState(onRetry: onRetry)
        : _ErrorState(message: error, onRetry: onRetry);
  }
}

/// Karaoke view: highlights the line playback is on and keeps it in sight.
class _SyncedLyrics extends StatefulWidget {
  const new({
    required this.trackId,
    required this.lines,
    required this.currentLine,
    required this.translate,
    required this.translating,
    required this.onLineTap,
    required this.accent,
    this.error,
    this.onRetry,
  });

  /// Identity of the track whose lyrics these are.
  final String trackId;

  final List<LyricLine> lines;
  final int currentLine;
  final bool translate;

  /// Whether the translation of the lines is in flight.
  final bool translating;

  /// Why the translation failed, when it did.
  final String? error;

  /// Retries the failed translation; null when there is nothing to retry.
  final VoidCallback? onRetry;

  /// Seeks playback to the tapped line.
  final ValueChanged<LyricLine> onLineTap;

  final Color accent;

  @override
  State<_SyncedLyrics> createState() => _SyncedLyricsState();
}

class _SyncedLyricsState extends State<_SyncedLyrics> {
  final _scroll = ScrollController();
  final _lineKeys = <GlobalKey>[];

  /// Whether the view follows the active line.
  ///
  /// A manual scroll turns it off, so the reader is never dragged away from the
  /// place they chose. It comes back on its own when playback reaches the lines
  /// they are looking at, so the karaoke highlight keeps working.
  var _follow = true;

  /// Whether a finger is on the lyrics right now.
  var _pointerDown = false;

  /// Whether the active line was visible when the last change happened.
  ///
  /// The follow only comes back when the active line enters the viewport, not
  /// when it was already on screen when the reader scrolled, so scrolling a
  /// little ahead keeps the chosen spot.
  var _activeLineWasVisible = true;

  @override
  void initState() {
    super.initState();
    _growKeys();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
  }

  @override
  void didUpdateWidget(covariant _SyncedLyrics oldWidget) {
    super.didUpdateWidget(oldWidget);
    _growKeys();

    if (oldWidget.trackId != widget.trackId) {
      // Another track: its lyrics start from the top, not from the last line.
      _follow = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
      return;
    }
    if (widget.currentLine == oldWidget.currentLine) return;

    final lineVisible = _isLineVisible(widget.currentLine);
    // Playback reached the lines the reader scrolled to: take the view back.
    if (!_follow &&
        !_pointerDown &&
        !(_scroll.hasClients && _scroll.position.isScrollingNotifier.value) &&
        !_activeLineWasVisible &&
        lineVisible) {
      _follow = true;
    }
    _activeLineWasVisible = lineVisible;
    if (_follow) _scrollToCurrent();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _growKeys() {
    while (_lineKeys.length < widget.lines.length) {
      _lineKeys.add(GlobalKey());
    }
  }

  void _scrollToCurrent() {
    _scrollToLine(widget.currentLine);
  }

  void _scrollToLine(int index) {
    if (!mounted) return;
    if (index < 0 || index >= _lineKeys.length) return;
    final line = _lineKeys[index].currentContext;
    if (line == null) return;
    Scrollable.ensureVisible(
      line,
      alignment: _activeLineAlignment,
      duration: AppDurations.lyricsScroll,
      curve: Curves.easeOutCubic,
    );
  }

  /// Whether line [index] is inside the visible part of the lyrics list.
  bool _isLineVisible(int index) {
    if (index < 0 || index >= _lineKeys.length || !_scroll.hasClients) {
      return false;
    }
    final context = _lineKeys[index].currentContext;
    final box = context?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return false;

    final lineTop = RenderAbstractViewport.of(box)
        .getOffsetToReveal(box, 0)
        .offset;
    final position = _scroll.position;
    return lineTop < position.pixels + position.viewportDimension &&
        lineTop + box.size.height > position.pixels;
  }

  /// Seeks to [line] and follows it from there.
  void _onLineTap(int index, LyricLine line) {
    widget.onLineTap(line);
    setState(() => _follow = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToLine(index));
  }

  bool _onScroll(ScrollNotification notification) {
    // Programmatic follow animations carry no drag details and only switch the
    // user direction when they go idle; a drag or a wheel does. That turns the
    // follow off, so playback never pulls the reader back.
    final userScrolled = switch (notification) {
      ScrollStartNotification(:final dragDetails) => dragDetails != null,
      ScrollUpdateNotification(:final dragDetails) => dragDetails != null,
      UserScrollNotification(:final direction) =>
        direction != ScrollDirection.idle,
      _ => false,
    };
    if (userScrolled) _follow = false;
    if (notification is ScrollEndNotification) {
      _activeLineWasVisible = _isLineVisible(widget.currentLine);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Room above the first line and below the last one, so both can sit at
        // the same height as any other active line.
        final height = constraints.maxHeight;
        final padding = EdgeInsets.only(
          top: height * _activeLineAlignment,
          bottom: height * (1 - _activeLineAlignment),
        );

        return Column(
          children: [
            _TranslationStatus(
              translating: widget.translating,
              error: widget.error,
              onRetry: widget.onRetry,
            ),
            Expanded(
              child: Listener(
                // Any touch on the lyrics takes them over before the follow
                // animation can move the line again.
                onPointerDown: (_) {
                  _pointerDown = true;
                  _follow = false;
                },
                onPointerUp: (_) => _pointerDown = false,
                onPointerCancel: (_) => _pointerDown = false,
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: _LyricsFade(
                    child: SingleChildScrollView(
                      controller: _scroll,
                      padding: padding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (
                            var index = 0;
                            index < widget.lines.length;
                            index++
                          )
                            _LyricLineTile(
                              key: _lineKeys[index],
                              line: widget.lines[index],
                              current: index == widget.currentLine,
                              translate: widget.translate,
                              accent: widget.accent,
                              onTap: () =>
                                  _onLineTap(index, widget.lines[index]),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One line of the karaoke view, with its translation slot when enabled.
///
/// Tapping a line seeks playback to it.
class _LyricLineTile extends StatelessWidget {
  const new({
    required this.line,
    required this.current,
    required this.translate,
    required this.onTap,
    required this.accent,
    super.key,
  });

  final LyricLine line;
  final bool current;
  final bool translate;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedDefaultTextStyle(
              duration: AppDurations.lyricsLine,
              curve: Curves.easeOut,
              style: AppTextStyles.lyrics.copyWith(
                color: current ? accent : AppColors.textSecondary,
                fontWeight: current ? FontWeight.w700 : FontWeight.w500,
              ),
              child: Text(line.text),
            ),
            if (translate && line.translation != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                line.translation!,
                style: AppTextStyles.trackArtist.copyWith(
                  color: AppColors.textSubtle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Unsynced lyrics, shown as stored.
class _PlainLyrics extends StatelessWidget {
  const new({
    required this.text,
    required this.translate,
    required this.translating,
    this.translation,
    this.error,
    this.onRetry,
  });

  final String text;
  final bool translate;

  /// Translation of the whole block, when the source provided one.
  final String? translation;

  /// Whether the translation of the block is in flight.
  final bool translating;

  /// Why the translation failed, when it did.
  final String? error;

  /// Retries the failed translation; null when there is nothing to retry.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return _LyricsFade(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TranslationStatus(
              translating: translating,
              error: error,
              onRetry: onRetry,
            ),
            Text(
              text,
              style: AppTextStyles.lyrics.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (translate && translation != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                translation!,
                style: AppTextStyles.trackArtist.copyWith(
                  color: AppColors.textSubtle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Progress or failure of the translation, above the lyrics.
class _TranslationStatus extends StatelessWidget {
  const new({required this.translating, this.error, this.onRetry});

  /// Whether a translation is in flight.
  final bool translating;

  /// Why the translation failed, when it did.
  final String? error;

  /// Retries the failed translation; null when there is nothing to retry.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (error != null && onRetry != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Text(
                l10n.translationUnavailable,
                style: AppTextStyles.trackArtist.copyWith(
                  color: AppColors.error,
                ),
              ),
            ),
            TextButton(onPressed: onRetry, child: Text(l10n.retry)),
          ],
        ),
      );
    }

    if (!translating) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          const SizedBox.square(
            dimension: AppSizing.inlineProgress,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            l10n.translatingLyrics,
            style: AppTextStyles.trackArtist.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fades the open edges of the lyrics so a cut line never hits the box border.
///
/// The very edge also gets a light blur, so lines fade out instead of ending
/// on a hard cut, like the reference the player follows.
class _LyricsFade extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  /// Blur applied to the faded edge.
  static const double _edgeBlur = 3;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.white,
              Colors.white,
              Colors.transparent,
            ],
            stops: [0, _edgeFade, 1 - _edgeFade, 1],
          ).createShader(rect),
          child: child,
        ),
        const _LyricsEdgeBlur(top: true),
        const _LyricsEdgeBlur(top: false),
      ],
    );
  }
}

/// Progressive blur over the top or bottom edge of the lyrics viewport.
class _LyricsEdgeBlur extends StatelessWidget {
  const new({required this.top});

  final bool top;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
      child: FractionallySizedBox(
        heightFactor: _edgeFade,
        child: IgnorePointer(
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => LinearGradient(
              begin: top ? Alignment.topCenter : Alignment.bottomCenter,
              end: top ? Alignment.bottomCenter : Alignment.topCenter,
              colors: const [Colors.white, Colors.transparent],
            ).createShader(rect),
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: _LyricsFade._edgeBlur,
                sigmaY: _LyricsFade._edgeBlur,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lyrics area with no lyrics for the track.
///
/// The online search already ran while the track opened; retrying runs it
/// again, and the remaining ways to fill the lyrics are listed below.
class _NoLyricsState extends StatelessWidget {
  const new({required this.onRetry});

  /// Runs the lyrics search again.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              context.icons.lyrics,
              size: AppSpacing.xl,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.lyricsNotFound,
              textAlign: TextAlign.center,
              style: AppTextStyles.trackTitle.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            TextButton(onPressed: onRetry, child: Text(l10n.retry)),
            _LyricsOption(icon: context.icons.edit, label: l10n.writeOrPaste),
            _LyricsOption(icon: context.icons.folder, label: l10n.importLrc),
            _LyricsOption(
              icon: context.icons.track,
              label: l10n.itsInstrumental,
            ),
          ],
        ),
      ),
    );
  }
}

/// One way to add lyrics; every one of them is still a placeholder.
class _LyricsOption extends ConsumerWidget {
  const new({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return InkWell(
      onTap: () => unawaited(AppToast.of(context, ref).show(l10n.comingSoon)),
      borderRadius: AppRadii.card,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Icon(icon, size: AppSpacing.lg, color: AppColors.textSecondary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Failure while reading or fetching the lyrics.
class _ErrorState extends StatelessWidget {
  const new({required this.message, required this.onRetry});

  final String message;

  /// Runs the lyrics search again.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              context.icons.error,
              size: AppSpacing.xl,
              color: AppColors.error,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.error,
              style: AppTextStyles.trackTitle.copyWith(color: AppColors.error),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.trackArtist.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(onPressed: onRetry, child: Text(l10n.retry)),
          ],
        ),
      ),
    );
  }
}

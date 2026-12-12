import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/share/domain/share_card_preview.dart';
import 'package:alloy/features/share/domain/share_format.dart';
import 'package:alloy/features/share/domain/share_lyrics_window.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';

/// Card preview shown while the listener edits the share.
///
/// The background is the exported card without lyrics. The lines are drawn as
/// live text over it, so the active line and the scroll change with the clip
/// exactly like Now Playing, without rasterizing the card again. The exported
/// file is drawn from the same layout: the video repaints the card when the
/// active line changes and the image keeps the line that is sounding.
class SharePreview extends StatefulWidget {
  /// Creates the preview of [format] with the latest [preview] frame.
  const new({
    required this.format,
    required this.preview,
    required this.rendering,
    this.lines = const <LyricLine>[],
    this.activeLine,
    super.key,
  });

  /// Shape of the card; sets the aspect ratio of the slot.
  final ShareFormat format;

  /// Latest rendered background, or null while the first one is drawn.
  final ShareCardPreview? preview;

  /// Whether a newer background is being drawn over the shown one.
  final bool rendering;

  /// Lyric lines the card shows; empty when the card has no lyrics.
  final List<LyricLine> lines;

  /// Line the editor marks as playing, or null when nothing sounds.
  final int? activeLine;

  /// Share of the screen height the preview may take.
  static const double _heightFactor = 0.42;

  @override
  State<SharePreview> createState() => _SharePreviewState();
}

class _SharePreviewState extends State<SharePreview> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final height =
        MediaQuery.sizeOf(context).height * SharePreview._heightFactor;
    final frame = widget.preview;

    return SizedBox(
      height: height,
      child: Center(
        child: Semantics(
          image: true,
          label: l10n.shareSong,
          child: AspectRatio(
            aspectRatio: widget.format.aspectRatio,
            child: ClipRRect(
              borderRadius: AppRadii.cardLarge,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: AppColors.surface),
                  if (frame != null)
                    Image.memory(
                      frame.background,
                      fit: BoxFit.fill,
                      gaplessPlayback: true,
                    )
                  else
                    const Center(child: CircularProgressIndicator()),
                  if (frame != null && widget.lines.isNotEmpty)
                    _LyricsWindow(
                      format: widget.format,
                      lines: widget.lines,
                      activeLine: widget.activeLine,
                      accent: Color(frame.accentArgb ?? 0xFFFFFFFF),
                    ),
                  if (widget.rendering && frame != null)
                    const Positioned(
                      top: AppSpacing.sm,
                      right: AppSpacing.sm,
                      child: SizedBox(
                        width: AppSpacing.lg,
                        height: AppSpacing.lg,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.textPrimary,
                          backgroundColor: AppColors.backdropScrim,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lyric lines clipped and faded to the card window.
///
/// Follows the active line the way Now Playing does: the current line is kept
/// at [ShareLyricsWindow.anchor] of the viewport and the rest slides.
class _LyricsWindow extends StatefulWidget {
  const new({
    required this.format,
    required this.lines,
    required this.activeLine,
    required this.accent,
  });

  final ShareFormat format;
  final List<LyricLine> lines;
  final int? activeLine;
  final Color accent;

  @override
  State<_LyricsWindow> createState() => _LyricsWindowState();
}

class _LyricsWindowState extends State<_LyricsWindow> {
  final _scroll = ScrollController();

  /// Key of every drawn line, for the follow animation.
  late List<GlobalKey> _keys = _keysFor(widget.lines);

  /// Height of the window in the last frame, to re-anchor when it changes.
  double? _viewport;

  @override
  void initState() {
    super.initState();
    _follow(animate: false);
  }

  @override
  void didUpdateWidget(covariant _LyricsWindow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.lines, widget.lines)) {
      _keys = _keysFor(widget.lines);
      _scroll.jumpTo(0);
      _follow(animate: false);
      return;
    }
    if (oldWidget.format != widget.format) {
      _follow(animate: false);
      return;
    }
    if (oldWidget.activeLine != widget.activeLine) _follow(animate: true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  List<GlobalKey> _keysFor(List<LyricLine> lines) {
    return [
      for (final line in lines)
        if (line.text.trim().isNotEmpty) GlobalKey(),
    ];
  }

  /// Moves the window to the active line, or back to the first one when idle.
  void _follow({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final target = _targetOffset();
      if (!animate) {
        _scroll.jumpTo(target);
        return;
      }
      _scroll.animateTo(
        target,
        duration: AppDurations.lyricsScroll,
        curve: Curves.easeOutCubic,
      );
    });
  }

  /// Scroll offset that leaves the active line at the window anchor.
  ///
  /// The same place the exported card uses: the top of the active entry at
  /// [ShareLyricsWindow.anchor] of the viewport.
  double _targetOffset() {
    final index = _rowOf(widget.activeLine);
    if (index == null) return 0;
    final context = _keys[index].currentContext;
    final box = context?.findRenderObject();
    if (box == null) return 0;
    final lineOffset = RenderAbstractViewport.of(box)
        .getOffsetToReveal(box, 0)
        .offset;
    final target =
        lineOffset -
        _scroll.position.viewportDimension * ShareLyricsWindow.anchor;
    return target.clamp(0, _scroll.position.maxScrollExtent);
  }

  /// Position in [_keys] of card line [line], skipping empty lines.
  int? _rowOf(int? line) {
    if (line == null) return null;
    var row = 0;
    for (var index = 0; index < widget.lines.length; index++) {
      if (widget.lines[index].text.trim().isEmpty) continue;
      if (index == line) return row;
      row++;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.format == ShareFormat.story;

    return Positioned.fill(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            final top = height * ShareLyricsWindow.top(story: story);
            final bottom = height * ShareLyricsWindow.bottom(story: story);
            final viewportHeight = bottom - top;
            if (_viewport != viewportHeight) {
              final resized = _viewport != null;
              _viewport = viewportHeight;
              if (resized) _follow(animate: false);
            }
            final row = viewportHeight / ShareLyricsWindow.rows;
            final fontSize = row * ShareLyricsWindow.fontShare;
            final gap = row * ShareLyricsWindow.gapShare;
            final margin = width * 84 / 1080;
            final active = widget.activeLine;

            return Stack(
              children: [
                Positioned(
                  left: 0,
                  top: top,
                  width: width,
                  height: viewportHeight,
                  child: ShaderMask(
                    shaderCallback: (rect) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x00FFFFFF),
                        Color(0xFFFFFFFF),
                        Color(0xFFFFFFFF),
                        Color(0x00FFFFFF),
                      ],
                      stops: [
                        0,
                        ShareLyricsWindow.fade,
                        1 - ShareLyricsWindow.fade,
                        1,
                      ],
                    ).createShader(rect),
                    blendMode: BlendMode.dstIn,
                    child: SingleChildScrollView(
                      controller: _scroll,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.only(
                        top: viewportHeight * ShareLyricsWindow.anchor,
                        bottom: viewportHeight * (1 - ShareLyricsWindow.anchor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final entry in _rows())
                            Padding(
                              key: _keys[entry.row],
                              padding: EdgeInsets.only(
                                left: margin,
                                right: margin,
                                bottom: gap,
                              ),
                              child: Text(
                                entry.line.text.trim(),
                                textAlign: TextAlign.left,
                                style: TextStyle(
                                  fontFamily: AppFonts.inter,
                                  fontSize: fontSize,
                                  height: 1.16,
                                  fontWeight: entry.index == active
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  // The idle card leads with a brighter first
                                  // line, like the exported still.
                                  color: entry.index == active
                                      ? widget.accent
                                      : active == null && entry.row == 0
                                      ? const Color(0xF2FFFFFF)
                                      : const Color(0xA6FFFFFF),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Drawn entries with the position in [_keys] of each one.
  List<({int row, int index, LyricLine line})> _rows() {
    final rows = <({int row, int index, LyricLine line})>[];
    for (var index = 0; index < widget.lines.length; index++) {
      if (widget.lines[index].text.trim().isEmpty) continue;
      rows.add((row: rows.length, index: index, line: widget.lines[index]));
    }
    return rows;
  }
}

import 'package:alloy/features/home/domain/home_sections.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Surface card with the library totals and the lyrics breakdown.
class StatisticsCard extends StatelessWidget {
  /// Creates the card for [statistics] and [lyrics].
  const new({
    required this.statistics,
    required this.lyrics,
    required this.onOpenLyrics,
    super.key,
  });

  /// Totals to show.
  final HomeStatistics statistics;

  /// Lyrics availability to show.
  final LyricsBreakdown lyrics;

  /// Opens the full Lyrics screen.
  final VoidCallback onOpenLyrics;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Material(
        color: AppColors.surface,
        borderRadius: AppRadii.card,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _StatTile(
                    count: statistics.trackCount,
                    label: l10n.libraryTracks,
                  ),
                  _StatTile(
                    count: statistics.albumCount,
                    label: l10n.libraryAlbums,
                  ),
                  _StatTile(
                    count: statistics.artistCount,
                    label: l10n.libraryArtists,
                  ),
                  _StatTile(
                    count: _lengthCount(statistics.totalDuration),
                    label: l10n.totalLength,
                    format: _lengthFormat(l10n, statistics.totalDuration),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              // Decoration from the reference design: the breakdown below
              // counts the real lyrics stored during the scan, and the row
              // opens the full Lyrics screen.
              InkWell(
                onTap: onOpenLyrics,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.lyrics,
                          style: AppTextStyles.trackTitle.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Icon(
                        context.icons.forward,
                        size: AppSizing.chipIcon,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _LyricsBar(lyrics: lyrics),
              const SizedBox(height: AppSpacing.md),
              _LyricsLegend(lyrics: lyrics),
            ],
          ),
        ),
      ),
    );
  }
}

/// Segmented bar with one segment per lyrics kind.
class _LyricsBar extends StatelessWidget {
  const new({required this.lyrics});

  final LyricsBreakdown lyrics;

  @override
  Widget build(BuildContext context) {
    final colors = _lyricsColors(context);
    final total = lyrics.total;
    if (total == 0) return const SizedBox.shrink();

    return ClipRRect(
      borderRadius: AppRadii.pill,
      child: SizedBox(
        height: AppSizing.lyricsBarHeight,
        child: Row(
          // Stretch gives every segment the full height of the bar; a plain
          // ColoredBox would collapse under the loose constraints.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSizing.activityBarGap,
          children: [
            for (final (count, color) in [
              (lyrics.synced, colors.synced),
              (lyrics.textOnly, colors.textOnly),
              (lyrics.none, colors.none),
            ])
              if (count > 0)
                Expanded(
                  flex: count,
                  child: ColoredBox(color: color),
                ),
          ],
        ),
      ),
    );
  }
}

/// Legend rows under the lyrics bar: dot, label and "count · percent".
class _LyricsLegend extends StatelessWidget {
  const new({required this.lyrics});

  final LyricsBreakdown lyrics;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = _lyricsColors(context);

    return Column(
      children: [
        for (final (count, color, label) in [
          (lyrics.synced, colors.synced, l10n.lyricsSynced),
          (lyrics.textOnly, colors.textOnly, l10n.lyricsTextOnly),
          (lyrics.none, colors.none, l10n.lyricsNone),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox.square(dimension: AppSizing.lyricsDot),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  l10n.lyricsStat(count, _percent(count, lyrics.total)),
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  int _percent(int count, int total) =>
      total == 0 ? 0 : (count * 100 / total).round();
}

/// Whole hours once the library lasts at least one hour, minutes otherwise.
///
/// The Length tile is narrow, and the references show whole hours there.
int _lengthCount(Duration duration) =>
    duration.inHours >= 1 ? duration.inHours : duration.inMinutes;

/// Formatter of the Length figure, matching the unit of [_lengthCount].
String Function(int) _lengthFormat(AppLocalizations l10n, Duration duration) =>
    duration.inHours >= 1 ? l10n.durationHours : l10n.durationMinutes;

/// Colors of the lyrics bar and its legend, derived from the active accent.
({Color synced, Color textOnly, Color none}) _lyricsColors(
  BuildContext context,
) {
  final accent = Theme.of(context).colorScheme.primary;
  // Halfway to the surface keeps "Text only" readable but clearly dimmer
  // than the synced segment, as in the visual references.
  return (
    synced: accent,
    textOnly: Color.lerp(accent, AppColors.surface, 0.5)!,
    none: AppColors.outline,
  );
}

/// One figure of the totals row, counted up from zero once it is visible.
class _StatTile extends StatefulWidget {
  const new({required this.count, required this.label, this.format});

  /// Value the figure counts up to.
  final int count;

  /// Label under the figure.
  final String label;

  /// Renders a figure value; defaults to the plain number.
  final String Function(int value)? format;

  @override
  State<_StatTile> createState() => _StatTileState();
}

class _StatTileState extends State<_StatTile>
    with SingleTickerProviderStateMixin {
  final Key _detectorKey = UniqueKey();
  late final AnimationController _controller;
  late Animation<int> _value;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppDurations.statCount,
      vsync: this,
    );
    _value = _tween(widget.count);
  }

  @override
  void didUpdateWidget(_StatTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count == widget.count) return;
    // A rescan changes the totals; replay the count so the figure reaches the
    // new value with the animation instead of jumping.
    _value = _tween(widget.count);
    if (_started) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // A cubic ease-out spends the last stretch of the run on the final counts,
  // so the figure lands instead of stopping dead. The 600 ms run keeps that
  // landing short enough not to feel slow.
  Animation<int> _tween(int end) => IntTween(
    begin: 0,
    end: end,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  void _start() {
    if (!mounted || _started) return;
    _started = true;
    _controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    final format = widget.format;

    return Expanded(
      child: VisibilityDetector(
        key: _detectorKey,
        onVisibilityChanged: (info) {
          if (info.visibleFraction > 0) _start();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedBuilder(
              animation: _value,
              builder: (context, _) => Text(
                format == null ? '${_value.value}' : format(_value.value),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.statValue.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.trackArtist.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

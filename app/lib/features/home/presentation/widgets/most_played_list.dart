import 'package:alloy/features/home/domain/home_sections.dart';
import 'package:alloy/features/home/presentation/home_callbacks.dart';
import 'package:alloy/features/home/presentation/widgets/media_carousel.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:material_ui/material_ui.dart';

/// Ranked list of the most played tracks with a week/month toggle.
///
/// Shows the first five entries until "See all" expands the list.
class MostPlayedList extends StatefulWidget {
  /// Creates the list; tapping a row plays the ranking from that track.
  const new({
    required this.entries,
    required this.period,
    required this.shownPeriod,
    required this.onPeriodChanged,
    required this.onPlay,
    super.key,
  });

  /// Ranked entries, best first.
  final List<MostPlayedEntry> entries;

  /// Active statistics window.
  final HomePeriod period;

  /// Window the [entries] belong to; it lags [period] while the chosen window
  /// loads, and the ranking cross-fades when it catches up.
  final HomePeriod shownPeriod;

  /// Switches the window.
  final OnPeriodChanged onPeriodChanged;

  /// Playback callback.
  final PlayTracksCallback onPlay;

  @override
  State<MostPlayedList> createState() => _MostPlayedListState();
}

class _MostPlayedListState extends State<MostPlayedList>
    with SingleTickerProviderStateMixin {
  static const int _collapsedCount = 5;

  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: AppDurations.rankingSwitch,
  );
  late final CurvedAnimation _revealCurve = CurvedAnimation(
    parent: _reveal,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  var _expanded = false;

  @override
  void dispose() {
    _revealCurve.dispose();
    _reveal.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    if (_expanded) {
      _reveal.forward();
    } else {
      _reveal.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entries = widget.entries;
    if (entries.isEmpty) return const SizedBox.shrink();
    final tracks = [for (final entry in entries) entry.track];
    final collapsed = entries.take(_collapsedCount).toList(growable: false);
    final extra = entries.skip(_collapsedCount).toList(growable: false);
    final primary = Theme.of(context).colorScheme.primary;

    return Column(
      children: [
        SectionHeader(
          title: l10n.mostPlayed,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppChoiceChip(
                label: l10n.week,
                selected: widget.period == HomePeriod.week,
                onTap: () => widget.onPeriodChanged(HomePeriod.week),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppChoiceChip(
                label: l10n.month,
                selected: widget.period == HomePeriod.month,
                onTap: () => widget.onPeriodChanged(HomePeriod.month),
              ),
            ],
          ),
        ),
        AnimatedBuilder(
          animation: _revealCurve,
          builder: (context, _) {
            // The extra rows stay mounted until the accordion finishes
            // closing, so they can slide away instead of vanishing.
            final showExtra =
                extra.isNotEmpty && (_expanded || _reveal.value > 0);
            return AnimatedSwitcher(
              duration: AppDurations.rankingSwitch,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.02),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              // The key follows the window that the entries belong to: it must
              // not follow the play counts, or the list would fade on every
              // recorded play while listening.
              child: Column(
                key: ValueKey(widget.shownPeriod),
                children: [
                  for (var i = 0; i < collapsed.length; i++)
                    MostPlayedRow(
                      rank: i + 1,
                      entry: collapsed[i],
                      onTap: () => widget.onPlay(tracks, i),
                    ),
                  if (showExtra)
                    SizeTransition(
                      sizeFactor: _revealCurve,
                      alignment: AlignmentDirectional.topStart,
                      child: FadeTransition(
                        opacity: _revealCurve,
                        child: Column(
                          children: [
                            for (var i = 0; i < extra.length; i++)
                              MostPlayedRow(
                                rank: _collapsedCount + i + 1,
                                entry: extra[i],
                                onTap: () =>
                                    widget.onPlay(tracks, _collapsedCount + i),
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (extra.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _toggle,
                        child: AnimatedSwitcher(
                          duration: AppDurations.navPill,
                          child: Text(
                            _expanded ? l10n.seeLess : l10n.seeAll,
                            key: ValueKey(_expanded),
                            style: AppTextStyles.body.copyWith(
                              color: primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

/// One ranked row: position, cover, title, artist and play count.
class MostPlayedRow extends StatelessWidget {
  /// Creates the row of [entry] at [rank].
  const new({
    required this.rank,
    required this.entry,
    required this.onTap,
    super.key,
  });

  /// Position of the row inside the ranking, starting at one.
  final int rank;

  /// Ranked entry shown by the row.
  final MostPlayedEntry entry;

  /// Plays the ranking from this row.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final track = entry.track;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.page,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            SizedBox(
              width: AppSpacing.xl,
              child: Text(
                '$rank',
                style: AppTextStyles.trackTitle.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            ArtworkImage(artworkRef: track.artworkRef),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.trackTitle.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (track.artist != null)
                    Text(
                      track.artist!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.trackArtist.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              l10n.playCount(entry.playCount),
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

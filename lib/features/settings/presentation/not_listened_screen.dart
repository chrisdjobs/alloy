import 'dart:async';

import 'package:alloy/core/result.dart';
import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/features/library/domain/duplicate_tracks.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Tracks grouped by how the listener left them, with batch deletion.
///
/// Passed tracks started and never finished; unfinished ones passed the play
/// threshold and never finished either. Finished tracks belong to neither, so
/// only "All" shows them. Every row can be marked and the marked ones are
/// deleted from the device in one call. The delete footer stays pinned above
/// the mini-player while only the rows scroll.
class NotListenedScreen extends ConsumerStatefulWidget {
  /// Creates the screen.
  const new({
    required this.tracks,
    required this.passedIds,
    required this.unfinishedIds,
    required this.onDelete,
    super.key,
  });

  /// Library tracks and their load state.
  final AsyncValue<List<Track>> tracks;

  /// Ids of the tracks started but never finished.
  final AsyncValue<Set<String>> passedIds;

  /// Ids of the tracks played past the threshold but never finished.
  final AsyncValue<Set<String>> unfinishedIds;

  /// Deletes [tracks] from the device; returns the ids that were removed.
  final Future<Result<Set<String>>> Function(Iterable<Track> tracks) onDelete;

  @override
  ConsumerState<NotListenedScreen> createState() => _NotListenedScreenState();
}

/// Filters of the not listened to list.
enum _NotListenedTab {
  /// Every track in the library.
  all,

  /// Tracks that started sounding and were left before the end.
  passed,

  /// Tracks played past the threshold and left before the end.
  unfinished,
}

class _NotListenedScreenState extends ConsumerState<NotListenedScreen> {
  _NotListenedTab _tab = _NotListenedTab.all;
  final _selected = <String>{};
  var _deleting = false;

  void _toggle(String trackId) {
    setState(() {
      if (!_selected.add(trackId)) _selected.remove(trackId);
    });
  }

  Future<void> _delete(List<Track> tracks) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final size = formatBytes(tracksSizeBytes(tracks), locale: locale);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.notListenedDeleteTitle),
        content: Text(
          l10n.notListenedDeleteConfirm(tracks.length, size),
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onAccent,
            ),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    final result = await widget.onDelete(tracks);
    if (!mounted) return;
    setState(() {
      _deleting = false;
      _selected.removeAll(result.valueOrNull ?? const <String>{});
    });
    if (result.failureOrNull != null) {
      await AppToast.of(context, ref).show(l10n.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          AlloyPageHeader(
            title: l10n.notListenedTitle,
            leading: IconButton(
              onPressed: () => context.pop(),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(context.icons.back, color: AppColors.textPrimary),
            ),
          ),
          Expanded(child: _body(l10n)),
        ],
      ),
    );
  }

  Widget _body(AppLocalizations l10n) {
    final libraryAsync = widget.tracks;
    final passedAsync = widget.passedIds;
    final unfinishedAsync = widget.unfinishedIds;

    if (libraryAsync.hasError ||
        passedAsync.hasError ||
        unfinishedAsync.hasError) {
      return Center(
        child: Text(
          l10n.error,
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
      );
    }
    if (!libraryAsync.hasValue ||
        !passedAsync.hasValue ||
        !unfinishedAsync.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }

    final locale = Localizations.localeOf(context).toLanguageTag();
    final library = libraryAsync.requireValue;
    final passedIds = passedAsync.requireValue;
    final unfinishedIds = unfinishedAsync.requireValue;
    final passed = [
      for (final track in library)
        if (passedIds.contains(track.id)) track,
    ];
    final unfinished = [
      for (final track in library)
        if (unfinishedIds.contains(track.id)) track,
    ];
    final counts = {
      _NotListenedTab.all: library.length,
      _NotListenedTab.passed: passed.length,
      _NotListenedTab.unfinished: unfinished.length,
    };
    final filtered = switch (_tab) {
      _NotListenedTab.all => library,
      _NotListenedTab.passed => passed,
      _NotListenedTab.unfinished => unfinished,
    };
    final visible = [...filtered]..sort(_biggestFirst);
    final selected = [
      for (final track in library)
        if (_selected.contains(track.id)) track,
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Text(
            l10n.notListenedDescription,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Row(
            children: [
              for (final (index, tab) in _NotListenedTab.values.indexed) ...[
                if (index > 0) const SizedBox(width: AppSpacing.sm),
                AppChoiceChip(
                  label: _tabLabel(l10n, tab, counts[tab]!),
                  selected: _tab == tab,
                  labelStyle: AppTextStyles.trackArtist,
                  onTap: () => setState(() => _tab = tab),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: visible.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  child: Text(
                    _emptyLabel(l10n, _tab),
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final track = visible[index];
                    return _NotListenedRow(
                      track: track,
                      locale: locale,
                      selected: _selected.contains(track.id),
                      neverFinished: unfinishedIds.contains(track.id),
                      onToggle: () => _toggle(track.id),
                    );
                  },
                ),
        ),
        _DeleteFooter(
          count: selected.length,
          size: formatBytes(tracksSizeBytes(selected), locale: locale),
          deleting: _deleting,
          onPressed: selected.isEmpty || _deleting
              ? null
              : () => unawaited(_delete(selected)),
        ),
      ],
    );
  }
}

int _biggestFirst(Track left, Track right) {
  return (right.fileSize ?? 0).compareTo(left.fileSize ?? 0);
}

String _tabLabel(AppLocalizations l10n, _NotListenedTab tab, int count) {
  return switch (tab) {
    _NotListenedTab.all => l10n.notListenedTabAll(count),
    _NotListenedTab.passed => l10n.notListenedTabPassed(count),
    _NotListenedTab.unfinished => l10n.notListenedTabUnfinished(count),
  };
}

String _emptyLabel(AppLocalizations l10n, _NotListenedTab tab) {
  return switch (tab) {
    _NotListenedTab.all => l10n.notListenedEmptyAll,
    _NotListenedTab.passed => l10n.notListenedEmptyPassed,
    _NotListenedTab.unfinished => l10n.notListenedEmptyUnfinished,
  };
}

/// One track of the list with its selection checkbox.
class _NotListenedRow extends StatelessWidget {
  const new({
    required this.track,
    required this.locale,
    required this.selected,
    required this.neverFinished,
    required this.onToggle,
  });

  final Track track;
  final String locale;
  final bool selected;
  final bool neverFinished;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final artist = track.artist;
    final size = track.fileSize;
    final date = track.dateAdded;
    final parts = <String>[
      if (artist != null && artist.isNotEmpty) artist,
      if (size != null) formatBytes(size, locale: locale),
      if (date != null)
        l10n.notListenedAddedOn(DateFormat.yMMMM(locale).format(date)),
    ];

    return InkWell(
      onTap: onToggle,
      splashFactory: NoSplash.splashFactory,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            ArtworkImage(artworkRef: track.artworkRef),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.trackTitle,
                  ),
                  if (parts.isNotEmpty)
                    Text(
                      parts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.trackArtist.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  if (neverFinished)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: _NeverFinishedBadge(label: l10n.notListenedBadge),
                    ),
                ],
              ),
            ),
            Checkbox(value: selected, onChanged: (_) => onToggle()),
          ],
        ),
      ),
    );
  }
}

/// Small error-toned pill that marks a track with no counted play.
class _NeverFinishedBadge extends StatelessWidget {
  const new({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.16),
        borderRadius: AppRadii.pill,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          label,
          style: AppTextStyles.trackArtist.copyWith(
            color: AppColors.error,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// Fixed bottom action that deletes the marked tracks.
class _DeleteFooter extends StatelessWidget {
  const new({
    required this.count,
    required this.size,
    required this.deleting,
    required this.onPressed,
  });

  final int count;
  final String size;
  final bool deleting;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.md,
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.error,
          foregroundColor: AppColors.onAccent,
          disabledBackgroundColor: AppColors.outline,
          disabledForegroundColor: AppColors.textMuted,
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.lg,
            horizontal: AppSpacing.xl,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.pill),
          textStyle: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        child: deleting
            ? const SizedBox.square(
                dimension: AppSizing.inlineProgress,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.onAccent,
                ),
              )
            : Text(l10n.notListenedDelete(count, size)),
      ),
    );
  }
}

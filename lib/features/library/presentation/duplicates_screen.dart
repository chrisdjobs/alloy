import 'dart:async';

import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/features/library/domain/duplicate_tracks.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/duplicate_group_card.dart';
import 'package:alloy/features/library/presentation/duplicates_notifier.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Duplicate copies grouped by song, with the copies to delete marked.
///
/// The first copy of every group starts marked for deletion and any copy can
/// be marked or unmarked. The delete footer stays pinned above the mini-player
/// while only the groups scroll.
class DuplicatesScreen extends ConsumerStatefulWidget {
  /// Creates the screen.
  const new({super.key});

  @override
  ConsumerState<DuplicatesScreen> createState() => _DuplicatesScreenState();
}

class _DuplicatesScreenState extends ConsumerState<DuplicatesScreen> {
  var _deleting = false;

  Future<void> _delete(List<Track> tracks) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final size = formatBytes(tracksSizeBytes(tracks), locale: locale);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.duplicatesDeleteTitle),
        content: Text(
          l10n.duplicatesDeleteConfirm(tracks.length, size),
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
    final failure = await ref.read(duplicatesProvider.notifier).delete(tracks);
    if (!mounted) return;
    setState(() => _deleting = false);
    if (failure == null) return;
    unawaited(AppToast.of(context, ref).show(l10n.error));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final library = ref.watch(libraryProvider).value ?? const <Track>[];
    final groups = duplicateGroups(library);
    final selectedIds = ref.watch(duplicatesProvider);
    final selected = [
      for (final group in groups)
        for (final track in group.tracks)
          if (selectedIds.contains(track.id)) track,
    ];

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          AlloyPageHeader(
            title: l10n.duplicatesTitle,
            leading: IconButton(
              onPressed: () => context.pop(),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(context.icons.back, color: AppColors.textPrimary),
            ),
          ),
          Expanded(
            child: groups.isEmpty
                ? _Empty(label: l10n.duplicatesEmpty)
                : ListView(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    children: [
                      for (final group in groups) ...[
                        DuplicateGroupCard(
                          group: group,
                          locale: locale,
                          selectedIds: selectedIds,
                          onToggle: (track) => ref
                              .read(duplicatesProvider.notifier)
                              .toggle(track.id),
                          onKeepGroup: () => ref
                              .read(duplicatesProvider.notifier)
                              .keepGroup(group.tracks),
                          onIncludeFirst: () => ref
                              .read(duplicatesProvider.notifier)
                              .includeFirst(group.tracks),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.xs,
                          AppSpacing.page,
                          0,
                        ),
                        child: Text(
                          l10n.duplicatesVersionsNote,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          if (groups.isNotEmpty)
            _DeleteFooter(
              count: selected.length,
              size: formatBytes(tracksSizeBytes(selected), locale: locale),
              deleting: _deleting,
              onPressed: selected.isEmpty || _deleting
                  ? null
                  : () => unawaited(_delete(selected)),
            ),
        ],
      ),
    );
  }
}

/// Fixed bottom section: the kept-copy note and the delete action.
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onAccent,
              disabledBackgroundColor: AppColors.error.withValues(alpha: 0.4),
              disabledForegroundColor: AppColors.onAccent,
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.lg,
                horizontal: AppSpacing.xl,
              ),
              shape: const RoundedRectangleBorder(borderRadius: AppRadii.pill),
              textStyle: AppTextStyles.body.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            child: deleting
                ? const SizedBox.square(
                    dimension: AppSizing.inlineProgress,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.onAccent,
                    ),
                  )
                : Text(l10n.duplicatesDeleteCopies(count, size)),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.duplicatesKeptNote,
            textAlign: TextAlign.center,
            style: AppTextStyles.trackArtist.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Message shown when the library has no duplicate groups.
class _Empty extends StatelessWidget {
  const new({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        0,
      ),
      child: Text(
        label,
        style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      ),
    );
  }
}

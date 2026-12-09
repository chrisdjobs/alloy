import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Hides every track of [tracks] from the library browse or the statistics.
///
/// The group flips as a whole: when all of its tracks are already hidden they
/// are shown again. The toast is taken before the write, because hiding may
/// remove the rows from the list that owns [context].
Future<void> hideTracks(
  BuildContext context,
  WidgetRef ref,
  List<Track> tracks, {
  required bool library,
}) async {
  if (tracks.isEmpty) return;
  final l10n = AppLocalizations.of(context);
  final toast = AppToast.of(context, ref);
  final repository = ref.read(libraryRepositoryProvider);

  bool isHidden(Track track) =>
      library ? track.isHiddenFromLibrary : track.isHiddenFromStatistics;
  final hidden = !tracks.every(isHidden);

  for (final track in tracks) {
    final result = library
        ? await repository.setTrackHiddenFromLibrary(track.id, hidden)
        : await repository.setTrackHiddenFromStatistics(track.id, hidden);
    if (result.failureOrNull != null) {
      await toast.show(l10n.error);
      return;
    }
  }
}

/// Asks for confirmation and deletes [tracks] from the device.
///
/// [message] is the confirmation body, so the caller names the artist, the
/// album or the selection. Completes with whether the files were deleted.
Future<bool> confirmDeleteTracks(
  BuildContext context,
  WidgetRef ref, {
  required List<Track> tracks,
  required String message,
}) async {
  if (tracks.isEmpty) return false;
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.delete),
      content: Text(
        message,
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
  if (confirmed != true || !context.mounted) return false;

  final toast = AppToast.of(context, ref);
  final result = await ref.read(libraryRepositoryProvider).deleteTracks(tracks);
  if (result.failureOrNull != null) {
    await toast.show(l10n.error);
    return false;
  }
  return true;
}

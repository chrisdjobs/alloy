import 'package:alloy/features/profile_backup/domain/profile_codec.dart';
import 'package:alloy/features/profile_backup/domain/profile_repository.dart';
import 'package:alloy/features/profile_backup/presentation/profile_backup_notifier.dart';
import 'package:alloy/features/profile_backup/presentation/widgets/profile_page.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Reads a profile file and applies only the categories the listener marks.
class ProfileImportScreen extends ConsumerStatefulWidget {
  /// Creates the screen.
  const new({super.key});

  @override
  ConsumerState<ProfileImportScreen> createState() =>
      _ProfileImportScreenState();
}

class _ProfileImportScreenState extends ConsumerState<ProfileImportScreen> {
  var _busy = false;

  Future<void> _choose() async {
    final l10n = AppLocalizations.of(context);
    final toast = AppToast.of(context, ref);

    setState(() => _busy = true);
    final picked = await ref.read(profileBackupProvider.notifier).pickProfile();
    if (!mounted) return;
    setState(() => _busy = false);

    final failure = picked.failureOrNull;
    if (failure != null) {
      await toast.show(
        ProfileCodec.isFromNewerVersion(failure)
            ? l10n.profileImportNewer
            : l10n.profileImportInvalid,
      );
      return;
    }
    final profile = picked.valueOrNull;
    // The listener closed the picker; nothing changes on this device.
    if (profile == null) return;

    final selection = await showDialog<ProfileImportSelection>(
      context: context,
      builder: (context) => const _ImportDialog(),
    );
    if (selection == null || !mounted) return;

    setState(() => _busy = true);
    final imported = await ref
        .read(profileBackupProvider.notifier)
        .importProfile(profile, selection: selection);
    if (!mounted) return;
    setState(() => _busy = false);

    await toast.show(
      imported.failureOrNull != null
          ? l10n.profileImportFailed
          : _reportMessage(l10n, imported.valueOrNull!, selection),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ProfileBackupPage(
      title: l10n.profileImportTitle,
      children: [
        ProfileIntroCard(
          icon: context.icons.refresh,
          body: l10n.profileImportBody,
        ),
        const SizedBox(height: AppSpacing.lg),
        ProfileActionButton(
          label: l10n.profileImportChoose,
          busyLabel: l10n.profileImportReading,
          busy: _busy,
          icon: context.icons.folder,
          onPressed: _choose,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            0,
          ),
          child: Text(
            l10n.profileImportFileHint,
            style: AppTextStyles.trackArtist.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

/// Summary of what the import brought over, shown in the toast.
String _reportMessage(
  AppLocalizations l10n,
  ProfileImportReport report,
  ProfileImportSelection selection,
) {
  final parts = <String>[
    if (selection.playlists && report.playlists > 0)
      l10n.profileImportReportLists(report.playlists),
    if (selection.playlists && report.tracks > 0)
      l10n.profileImportReportTracks(report.tracks),
    if (selection.favorites && report.favorites > 0)
      l10n.profileImportReportFavorites(report.favorites),
    if (selection.statistics && report.plays > 0)
      l10n.profileImportReportPlays(report.plays),
    if (selection.lyrics && report.lyrics > 0)
      l10n.profileImportReportLyrics(report.lyrics),
    if (selection.lyrics && report.translations > 0)
      l10n.profileImportReportTranslations(report.translations),
    if (report.missingTracks > 0)
      l10n.profileImportReportMissing(report.missingTracks),
  ];
  if (parts.isEmpty) {
    return selection.settings || selection.excludedFolders
        ? l10n.profileImportReportTitle
        : l10n.profileImportReportNothing;
  }
  return '${l10n.profileImportReportTitle}: ${parts.join(' · ')}';
}

/// Marked categories of one import.
class _ImportDialog extends StatefulWidget {
  const new();

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  var _settings = true;
  var _excludedFolders = true;
  var _lists = true;
  var _statistics = true;
  var _lyrics = true;

  bool get _any =>
      _settings || _excludedFolders || _lists || _statistics || _lyrics;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(l10n.profileImportDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.profileImportDialogBody,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _ImportCheck(
              title: l10n.profileImportSettings,
              subtitle: l10n.profileImportSettingsHint,
              value: _settings,
              onChanged: (value) => setState(() => _settings = value),
            ),
            _ImportCheck(
              title: l10n.profileImportExcludedFolders,
              subtitle: l10n.profileImportExcludedFoldersHint,
              value: _excludedFolders,
              onChanged: (value) => setState(() => _excludedFolders = value),
            ),
            _ImportCheck(
              title: l10n.profileImportLists,
              subtitle: l10n.profileImportListsHint,
              value: _lists,
              onChanged: (value) => setState(() => _lists = value),
            ),
            _ImportCheck(
              title: l10n.profileImportStatistics,
              subtitle: l10n.profileImportStatisticsHint,
              value: _statistics,
              onChanged: (value) => setState(() => _statistics = value),
            ),
            _ImportCheck(
              title: l10n.profileImportLyrics,
              subtitle: l10n.profileImportLyricsHint,
              value: _lyrics,
              onChanged: (value) => setState(() => _lyrics = value),
            ),
            if (!_any)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  l10n.profileImportNothingSelected,
                  style: AppTextStyles.trackArtist.copyWith(
                    color: AppColors.error,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _any
              ? () => Navigator.of(context).pop(
                  ProfileImportSelection(
                    settings: _settings,
                    excludedFolders: _excludedFolders,
                    playlists: _lists,
                    favorites: _lists,
                    statistics: _statistics,
                    lyrics: _lyrics,
                  ),
                )
              : null,
          child: Text(l10n.profileImportAction),
        ),
      ],
    );
  }
}

/// One checkbox with the explanation of its category.
class _ImportCheck extends StatelessWidget {
  const new({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: value,
      onChanged: (checked) => onChanged(checked ?? false),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      activeColor: Theme.of(context).colorScheme.primary,
      checkColor: AppColors.onAccent,
      title: Text(title, style: AppTextStyles.trackTitle),
      subtitle: Text(
        subtitle,
        style: AppTextStyles.trackArtist.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

import 'package:alloy/features/profile_backup/presentation/profile_backup_notifier.dart';
import 'package:alloy/features/profile_backup/presentation/widgets/profile_page.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Saves the settings, lists and listening history as a profile file.
///
/// The file never carries audio: moving to another device means moving the
/// data the listener built inside Alloy, not the music itself.
class ProfileExportScreen extends ConsumerStatefulWidget {
  /// Creates the screen.
  const new({super.key});

  @override
  ConsumerState<ProfileExportScreen> createState() =>
      _ProfileExportScreenState();
}

class _ProfileExportScreenState extends ConsumerState<ProfileExportScreen> {
  var _saving = false;

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final toast = AppToast.of(context, ref);
    setState(() => _saving = true);
    final result = await ref
        .read(profileBackupProvider.notifier)
        .exportProfile();
    if (!mounted) return;
    setState(() => _saving = false);
    final path = result.valueOrNull;
    await toast.show(
      path == null ? l10n.profileExportFailed : l10n.profileExportedTo(path),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ProfileBackupPage(
      title: l10n.profileExportTitle,
      children: [
        ProfileIntroCard(
          icon: context.icons.save,
          body: l10n.profileExportBody,
        ),
        const SizedBox(height: AppSpacing.lg),
        ProfileActionButton(
          label: l10n.profileExportAction,
          busyLabel: l10n.profileExportSaving,
          busy: _saving,
          icon: context.icons.save,
          onPressed: _save,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            0,
          ),
          child: Text(
            l10n.profileExportNote,
            style: AppTextStyles.trackArtist.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
        ProfileSection(title: l10n.profileExportIncludesTitle),
        ProfileRow(
          icon: context.icons.appearance,
          title: l10n.profileSettingsSection,
          subtitle: l10n.profileSettingsHint,
        ),
        ProfileRow(
          icon: context.icons.playlistAdd,
          title: l10n.profileListsSection,
          subtitle: l10n.profileListsHint,
        ),
        ProfileRow(
          icon: context.icons.topPlayed,
          title: l10n.profileStatisticsSection,
          subtitle: l10n.profileStatisticsHint,
        ),
        ProfileRow(
          icon: context.icons.lyrics,
          title: l10n.profileLyricsSection,
          subtitle: l10n.profileLyricsHint,
        ),
        ProfileRow(
          icon: context.icons.folder,
          title: l10n.profileExcludedFoldersSection,
          subtitle: l10n.profileExcludedFoldersHint,
        ),
        ProfileSection(title: l10n.profileImportSection),
        ProfileRow(
          icon: context.icons.refresh,
          title: l10n.profileImportTitle,
          subtitle: l10n.profileImportSummary,
          onTap: () => context.push('/settings/backup/import'),
        ),
      ],
    );
  }
}

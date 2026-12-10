import 'dart:async';

import 'package:alloy/features/updater/presentation/updater_notifier.dart';
import 'package:alloy/features/updater/presentation/updater_state.dart';
import 'package:alloy/features/updater/presentation/widgets/update_widgets.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the dialog that follows a release until it is installed or skipped.
///
/// The barrier does not close it: a download in progress must be cancelled or
/// the release postponed on purpose.
Future<void> showUpdateDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => const UpdateDialog(),
  );
}

/// Dialog driven by the updater state.
class UpdateDialog extends ConsumerWidget {
  /// Creates the dialog.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(updaterProvider);
    final notifier = ref.read(updaterProvider.notifier);
    final version = state.manifest?.versionName;
    final title = version == null
        ? l10n.updatesTitle
        : l10n.updatesAvailable(version);

    final (Widget content, List<Widget> actions) = switch (state.phase) {
      UpdatePhase.available => (
        UpdateNotes(
          title: l10n.updatesNotes,
          notes: state.manifest?.notes ?? '',
        ),
        [
          TextButton(
            onPressed: () {
              unawaited(notifier.postpone());
              Navigator.of(context).pop();
            },
            child: Text(l10n.updatesLater),
          ),
          FilledButton(
            onPressed: () => unawaited(notifier.installUpdate()),
            child: Text(l10n.updatesUpdate),
          ),
        ],
      ),
      UpdatePhase.downloading => (
        UpdateProgress(
          received: state.receivedBytes,
          total: state.totalBytes,
          label: l10n.updatesDownloading,
        ),
        [
          TextButton(
            onPressed: notifier.cancelDownload,
            child: Text(l10n.cancel),
          ),
        ],
      ),
      UpdatePhase.readyToInstall => (
        Text(
          l10n.updatesReady,
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        [
          TextButton(
            onPressed: () {
              notifier.dismiss();
              Navigator.of(context).pop();
            },
            child: Text(l10n.updatesLater),
          ),
          FilledButton(
            onPressed: () => unawaited(notifier.installUpdate()),
            child: Text(l10n.updatesInstall),
          ),
        ],
      ),
      UpdatePhase.permissionRequired => (
        Text(
          l10n.updatesPermissionBody,
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        [
          TextButton(
            onPressed: () {
              notifier.dismiss();
              Navigator.of(context).pop();
            },
            child: Text(l10n.close),
          ),
          TextButton(
            onPressed: () => unawaited(notifier.installUpdate()),
            child: Text(l10n.updatesInstall),
          ),
          FilledButton(
            onPressed: () => unawaited(notifier.openInstallSettings()),
            child: Text(l10n.updatesOpenSettings),
          ),
        ],
      ),
      UpdatePhase.installing => (
        Row(
          children: [
            const SizedBox.square(
              dimension: AppSizing.inlineProgress,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                l10n.updatesInstalling,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const <Widget>[],
      ),
      UpdatePhase.failed => (
        Text(
          l10n.updatesFailed,
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        [
          TextButton(
            onPressed: () {
              notifier.dismiss();
              Navigator.of(context).pop();
            },
            child: Text(l10n.close),
          ),
          FilledButton(
            onPressed: () => unawaited(notifier.check()),
            child: Text(l10n.retry),
          ),
        ],
      ),
      UpdatePhase.checking => (
        Text(
          l10n.updatesChecking,
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        [
          TextButton(
            onPressed: () {
              notifier.dismiss();
              Navigator.of(context).pop();
            },
            child: Text(l10n.close),
          ),
        ],
      ),
      UpdatePhase.idle || UpdatePhase.upToDate => (
        Text(
          l10n.updatesUpToDate,
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.close),
          ),
        ],
      ),
    };

    return AlertDialog(
      backgroundColor: AppColors.surface,
      scrollable: true,
      title: Text(title, style: AppTextStyles.title),
      content: content,
      actions: actions,
    );
  }
}

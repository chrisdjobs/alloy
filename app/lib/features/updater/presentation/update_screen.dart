import 'dart:async';

import 'package:alloy/features/updater/domain/update_providers.dart';
import 'package:alloy/features/updater/presentation/update_notifications_notifier.dart';
import 'package:alloy/features/updater/presentation/updater_notifier.dart';
import 'package:alloy/features/updater/presentation/updater_state.dart';
import 'package:alloy/features/updater/presentation/widgets/update_widgets.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Version of the running build, read once per session.
final _packageVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version}+${info.buildNumber}';
});

/// Settings screen that checks for a new release and applies it.
class UpdateScreen extends ConsumerWidget {
  /// Creates the screen.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(updaterProvider);
    final version = ref.watch(_packageVersionProvider).value;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          AlloyPageHeader(
            title: l10n.updatesTitle,
            leading: IconButton(
              onPressed: () => context.pop(),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(context.icons.back, color: AppColors.textPrimary),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              children: [
                const SizedBox(height: AppSpacing.xl),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (version != null)
                        Center(
                          child: UpdateVersionText(
                            label: l10n.updatesInstalled(version),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.xl),
                      const _NotificationsRow(),
                      const SizedBox(height: AppSpacing.xl),
                      _PhaseBody(state: state),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Switch that keeps the daily background check scheduled.
///
/// It lives on this screen instead of the general settings one because the
/// updater screen is the only place that exists in the `web` flavor.
class _NotificationsRow extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The switch only makes sense where the updater exists: the route is
    // compiled into every flavor, but only the web build wires the store.
    if (!ref.watch(updaterEnabledProvider)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final enabled = ref.watch(updateNotificationsProvider);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.updatesNotificationsTitle, style: AppTextStyles.title),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.updatesNotificationsSummary,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Switch(
          value: enabled.value ?? false,
          onChanged: enabled.isLoading
              ? null
              : (next) => unawaited(_setEnabled(context, ref, next)),
          activeThumbColor: AppColors.onAccent,
          activeTrackColor: Theme.of(context).colorScheme.primary,
          inactiveThumbColor: AppColors.textMuted,
          inactiveTrackColor: AppColors.outline,
        ),
      ],
    );
  }

  Future<void> _setEnabled(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    // The switch may be rebuilt by the state change; keep the pieces that
    // belong to this context before awaiting the permission prompt.
    final toast = AppToast.of(context, ref);
    final l10n = AppLocalizations.of(context);
    final stored = await ref
        .read(updateNotificationsProvider.notifier)
        .setEnabled(enabled);
    if (stored || !enabled) return;
    await toast.show(l10n.updatesNotificationsDenied);
  }
}

/// Body that follows the updater phase.
class _PhaseBody extends ConsumerWidget {
  const new({required this.state});

  final UpdaterState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(updaterProvider.notifier);
    final icons = context.icons;

    switch (state.phase) {
      case UpdatePhase.idle:
        return UpdateStatusMessage(
          icon: icons.refresh,
          message: l10n.updatesSummary,
          button: UpdateButton(
            label: l10n.updatesCheck,
            onPressed: () => unawaited(notifier.check()),
          ),
        );
      case UpdatePhase.checking:
        return UpdateStatusMessage(
          icon: icons.refresh,
          message: l10n.updatesChecking,
          button: const Center(
            child: SizedBox.square(
              dimension: AppSizing.inlineProgress,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      case UpdatePhase.upToDate:
        return UpdateStatusMessage(
          icon: icons.check,
          message: l10n.updatesUpToDate,
          button: UpdateButton(
            label: l10n.updatesCheck,
            primary: false,
            onPressed: () => unawaited(notifier.check()),
          ),
        );
      case UpdatePhase.available:
        return _AvailableBody(
          state: state,
          onUpdate: () => unawaited(notifier.installUpdate()),
        );
      case UpdatePhase.downloading:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            UpdateProgress(
              received: state.receivedBytes,
              total: state.totalBytes,
              label: l10n.updatesDownloading,
            ),
            const SizedBox(height: AppSpacing.lg),
            UpdateButton(
              label: l10n.cancel,
              primary: false,
              onPressed: notifier.cancelDownload,
            ),
          ],
        );
      case UpdatePhase.readyToInstall:
        return UpdateStatusMessage(
          icon: icons.check,
          message: l10n.updatesReady,
          button: UpdateButton(
            label: l10n.updatesInstall,
            onPressed: () => unawaited(notifier.installUpdate()),
          ),
        );
      case UpdatePhase.permissionRequired:
        return _PermissionBody(
          onSettings: () => unawaited(notifier.openInstallSettings()),
          onInstall: () => unawaited(notifier.installUpdate()),
        );
      case UpdatePhase.installing:
        return UpdateStatusMessage(
          icon: icons.refresh,
          message: l10n.updatesInstalling,
          button: const Center(
            child: SizedBox.square(
              dimension: AppSizing.inlineProgress,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      case UpdatePhase.failed:
        return UpdateStatusMessage(
          icon: icons.error,
          message: l10n.updatesFailed,
          button: UpdateButton(
            label: l10n.retry,
            onPressed: () => unawaited(notifier.check()),
          ),
        );
    }
  }
}

/// New release: version, notes and the update action.
class _AvailableBody extends StatelessWidget {
  const new({required this.state, required this.onUpdate});

  final UpdaterState state;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final version = state.manifest?.versionName ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.updatesAvailable(version),
          style: AppTextStyles.title.copyWith(color: AppColors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.lg),
        UpdateNotes(
          title: l10n.updatesNotes,
          notes: state.manifest?.notes ?? '',
        ),
        const SizedBox(height: AppSpacing.xl),
        UpdateButton(label: l10n.updatesUpdate, onPressed: onUpdate),
      ],
    );
  }
}

/// Explains the install permission and offers both ways forward.
class _PermissionBody extends StatelessWidget {
  const new({required this.onSettings, required this.onInstall});

  final VoidCallback onSettings;
  final VoidCallback onInstall;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.updatesPermissionTitle,
          style: AppTextStyles.title.copyWith(color: AppColors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.updatesPermissionBody,
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
        UpdateButton(label: l10n.updatesOpenSettings, onPressed: onSettings),
        const SizedBox(height: AppSpacing.sm),
        UpdateButton(
          label: l10n.updatesInstall,
          primary: false,
          onPressed: onInstall,
        ),
      ],
    );
  }
}

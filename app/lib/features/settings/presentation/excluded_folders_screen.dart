import 'dart:async';

import 'package:alloy/features/library/domain/device_scan_exclusions.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Folders the device scan skips, with the built-in list and the custom ones.
class ExcludedFoldersScreen extends ConsumerStatefulWidget {
  /// Creates the screen.
  const new({super.key});

  @override
  ConsumerState<ExcludedFoldersScreen> createState() =>
      _ExcludedFoldersScreenState();
}

class _ExcludedFoldersScreenState extends ConsumerState<ExcludedFoldersScreen> {
  final _folder = TextEditingController();

  @override
  void dispose() {
    _folder.dispose();
    super.dispose();
  }

  void _add() {
    final folder = _folder.text.trim();
    if (folder.isEmpty) return;

    final current = ref.read(settingsProvider).excludedFolders;
    final exists = current.any(
      (value) => value.toLowerCase() == folder.toLowerCase(),
    );
    if (!exists) {
      unawaited(
        ref.read(settingsProvider.notifier).setExcludedFolders([
          ...current,
          folder,
        ]),
      );
    }
    _folder.clear();
    setState(() {});
  }

  void _remove(String folder) {
    final current = ref.read(settingsProvider).excludedFolders;
    unawaited(
      ref.read(settingsProvider.notifier).setExcludedFolders([
        for (final value in current)
          if (value != folder) value,
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final custom = ref.watch(settingsProvider).excludedFolders;
    final canAdd = _folder.text.trim().isNotEmpty;

    return SettingsSubScreen(
      title: l10n.excludedFoldersTitle,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            0,
          ),
          child: Text(
            l10n.excludedFoldersBody,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            0,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _folder,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _add(),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l10n.excludedFoldersAddHint,
                    border: const OutlineInputBorder(
                      borderRadius: AppRadii.card,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton.filled(
                onPressed: canAdd ? _add : null,
                tooltip: l10n.excludedFoldersAddAction,
                icon: Icon(context.icons.add),
              ),
            ],
          ),
        ),
        SettingsSection(title: l10n.excludedFoldersCustomSection),
        if (custom.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Text(
              l10n.excludedFoldersEmpty,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          for (final folder in custom)
            _CustomFolderRow(folder: folder, onRemove: () => _remove(folder)),
        SettingsSection(title: l10n.excludedFoldersAutomaticSection),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Text(
            defaultExcludedFolderNames.join(', '),
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _CustomFolderRow extends StatelessWidget {
  const new({required this.folder, required this.onRemove});

  final String folder;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Icon(
            context.icons.folder,
            size: AppSizing.settingsRowIcon,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Text(
              folder,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.title,
            ),
          ),
          IconButton(
            onPressed: onRemove,
            tooltip: AppLocalizations.of(context).excludedFoldersRemove,
            icon: Icon(context.icons.close, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

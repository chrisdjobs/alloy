import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the menu of the downloader screen.
Future<void> showDownloaderMenuSheet(
  BuildContext context, {
  required VoidCallback onDownloadFolder,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (context) =>
        DownloaderMenuSheet(onDownloadFolder: onDownloadFolder),
  );
}

/// Sheet with the quick actions of the downloader screen.
class DownloaderMenuSheet extends StatelessWidget {
  /// Creates the sheet.
  const new({required this.onDownloadFolder, super.key});

  /// Opens the storage settings where the downloads folder is picked.
  final VoidCallback onDownloadFolder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.md,
          bottom: AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: AppSizing.sheetHandleWidth,
                height: AppSizing.sheetHandleHeight,
                decoration: const BoxDecoration(
                  color: AppColors.outline,
                  borderRadius: AppRadii.pill,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: Text(l10n.downloaderTitle, style: AppTextStyles.title),
            ),
            const SizedBox(height: AppSpacing.sm),
            InkWell(
              onTap: () {
                Navigator.of(context).pop();
                onDownloadFolder();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                  vertical: AppSpacing.md,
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.downloadFolderTitle,
                            style: AppTextStyles.title,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            l10n.downloadFolderSheetHint,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Icon(
                      context.icons.forward,
                      size: 22,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

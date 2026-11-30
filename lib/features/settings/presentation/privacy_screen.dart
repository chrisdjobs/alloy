import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// What the app stores and what it never sends anywhere.
///
/// Alloy is local-first: there is no account, no telemetry and no network
/// service, so this screen is informational. It also opens the bundled
/// licenses, where the fonts and the rest of the third-party software show up.
class PrivacyScreen extends StatelessWidget {
  /// Creates the privacy screen.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SettingsSubScreen(
      title: l10n.privacyTitle,
      children: [
        SettingsSection(title: l10n.privacyDataSection),
        _Paragraph(l10n.privacyLocalBody),
        const SizedBox(height: AppSpacing.md),
        _Paragraph(l10n.privacyOfflineBody),
        SettingsSection(title: l10n.privacyLicensesSection),
        SettingsRow(
          icon: context.icons.licenses,
          title: l10n.openSourceLicenses,
          subtitle: l10n.openSourceLicensesHint,
          onTap: () => showLicensePage(
            context: context,
            applicationName: l10n.appTitle,
            applicationLegalese: 'GPL-3.0',
          ),
        ),
      ],
    );
  }
}

/// Body paragraph of the privacy statement.
class _Paragraph extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Text(
        text,
        style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      ),
    );
  }
}

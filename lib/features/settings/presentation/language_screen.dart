import 'dart:async';

import 'package:alloy/features/settings/presentation/settings_labels.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Language of the app and of the lyrics translation.
class LanguageScreen extends ConsumerWidget {
  /// Creates the language screen.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return SettingsSubScreen(
      title: l10n.languageTitle,
      children: [
        const SizedBox(height: AppSpacing.sm),
        _GlobalLanguageCard(
          title: l10n.globalLanguage,
          subtitle: languageName(l10n, settings.localeCode),
          onTap: () => unawaited(_pickLanguage(context, ref)),
        ),
        SettingsSection(title: l10n.lyricsTranslationSection),
        SettingsToggleRow(
          title: l10n.autoTranslateLyrics,
          subtitle: l10n.autoTranslateLyricsSubtitle,
          value: settings.autoTranslateLyrics,
          onChanged: (value) =>
              unawaited(notifier.setAutoTranslateLyrics(value)),
        ),
        SettingsRow(
          icon: context.icons.language,
          title: l10n.translationLanguage,
          subtitle: _translationLanguageName(
            l10n,
            settings.translationLanguage,
          ),
          onTap: () => unawaited(_pickTranslationLanguage(context, ref)),
        ),
      ],
    );
  }
}

/// Card that opens the language picker of the whole app.
class _GlobalLanguageCard extends StatelessWidget {
  const new({required this.title, required this.subtitle, required this.onTap});

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Icon(
                  context.icons.language,
                  size: AppSizing.settingsRowIcon,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: AppTextStyles.title),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        subtitle,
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
      ),
    );
  }
}

/// Opens the picker of the language of the whole app.
Future<void> _pickLanguage(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  final current = ref.read(settingsProvider).localeCode;
  final options = <(String?, String)>[
    (null, l10n.systemLanguage),
    ('en', l10n.languageEnglish),
    ('es', l10n.languageSpanish),
  ];

  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(l10n.globalLanguage, style: AppTextStyles.title),
      contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final (code, label) in options)
              _LanguageOption(
                label: label,
                selected: current == code,
                onTap: () {
                  unawaited(
                    ref.read(settingsProvider.notifier).setLocale(code),
                  );
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    ),
  );
}

/// One option of the language picker; the active one carries a full radio.
class _LanguageOption extends StatelessWidget {
  const new({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            _SelectionRadio(selected: selected),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(label, style: AppTextStyles.trackTitle)),
          ],
        ),
      ),
    );
  }
}

/// Opens the list of target languages of the lyrics translation.
Future<void> _pickTranslationLanguage(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  final current = ref.read(settingsProvider).translationLanguage;

  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(l10n.translationLanguage, style: AppTextStyles.title),
      contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            _TranslationLanguageOption(
              label: l10n.systemLanguage,
              selected: current.isEmpty,
              onTap: () {
                unawaited(
                  ref
                      .read(settingsProvider.notifier)
                      .setTranslationLanguage(''),
                );
                Navigator.of(context).pop();
              },
            ),
            for (final option in _translationLanguages)
              _TranslationLanguageOption(
                label: option.name,
                selected: current == option.code,
                onTap: () {
                  unawaited(
                    ref
                        .read(settingsProvider.notifier)
                        .setTranslationLanguage(option.code),
                  );
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    ),
  );
}

/// Target languages offered by the translation picker, named in themselves.
const _translationLanguages = <({String code, String name})>[
  (code: 'en', name: 'English'),
  (code: 'es', name: 'Español'),
  (code: 'fr', name: 'Français'),
  (code: 'de', name: 'Deutsch'),
  (code: 'it', name: 'Italiano'),
  (code: 'pt', name: 'Português'),
  (code: 'ja', name: '日本語'),
  (code: 'ko', name: '한국어'),
  (code: 'zh', name: '中文'),
  (code: 'ru', name: 'Русский'),
  (code: 'ar', name: 'العربية'),
  (code: 'hi', name: 'हिन्दी'),
];

/// Localized name of the translation target [code]; empty follows the device.
String _translationLanguageName(AppLocalizations l10n, String code) {
  if (code.isEmpty) return l10n.systemLanguage;
  for (final option in _translationLanguages) {
    if (option.code == code) return option.name;
  }
  return code;
}

/// One option of the translation language picker.
class _TranslationLanguageOption extends StatelessWidget {
  const new({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            _SelectionRadio(selected: selected),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(label, style: AppTextStyles.trackTitle)),
          ],
        ),
      ),
    );
  }
}

/// Radio mark of a language option: hollow when off, filled when on.
class _SelectionRadio extends StatelessWidget {
  const new({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Container(
      width: AppSizing.selectionDot,
      height: AppSizing.selectionDot,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? color : AppColors.textMuted,
          width: AppSizing.selectionDotStroke,
        ),
      ),
      child: selected
          ? Container(
              width: AppSizing.selectionDot / 2,
              height: AppSizing.selectionDot / 2,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            )
          : null,
    );
  }
}

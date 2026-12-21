import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/domain/equalizer.dart';
import 'package:alloy/l10n/app_localizations.dart';

/// Localized name of the language override [code]; null follows the system.
String languageName(AppLocalizations l10n, String? code) {
  return switch (code) {
    'en' => l10n.languageEnglish,
    'es' => l10n.languageSpanish,
    _ => l10n.systemLanguage,
  };
}

/// Localized name of an icon [pack].
String iconPackName(AppLocalizations l10n, AppIconPack pack) {
  return switch (pack) {
    AppIconPack.lucide => l10n.iconPackLucide,
    AppIconPack.material => l10n.iconPackMaterial,
  };
}

/// Localized name of a widget [shape].
String widgetShapeName(AppLocalizations l10n, WidgetShape shape) {
  return switch (shape) {
    WidgetShape.bar => l10n.optionBar,
    WidgetShape.square => l10n.widgetShapeSquare,
    WidgetShape.coverEdge => l10n.widgetShapeCoverEdge,
  };
}

/// Localized name of a widget [background].
String widgetBackgroundName(
  AppLocalizations l10n,
  WidgetBackground background,
) {
  return switch (background) {
    WidgetBackground.coverColor => l10n.optionCoverColor,
    WidgetBackground.blurredCover => l10n.optionBlurredCover,
    WidgetBackground.dark => l10n.optionDark,
    WidgetBackground.translucent => l10n.widgetBackgroundTranslucent,
  };
}

/// Localized name of an equalizer [preset].
String equalizerPresetName(AppLocalizations l10n, EqualizerPreset preset) {
  return switch (preset) {
    EqualizerPreset.bassBoost => l10n.equalizerPresetBassBoost,
    EqualizerPreset.trebleBoost => l10n.equalizerPresetTrebleBoost,
    EqualizerPreset.dance => l10n.equalizerPresetDance,
    EqualizerPreset.classical => l10n.equalizerPresetClassical,
    EqualizerPreset.rock => l10n.equalizerPresetRock,
    EqualizerPreset.pop => l10n.equalizerPresetPop,
    EqualizerPreset.jazz => l10n.equalizerPresetJazz,
    EqualizerPreset.flat => l10n.equalizerPresetFlat,
    EqualizerPreset.custom => l10n.equalizerPresetCustom,
  };
}

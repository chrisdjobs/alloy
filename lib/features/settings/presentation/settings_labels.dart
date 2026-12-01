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

/// Localized name of an equalizer [preset].
String equalizerPresetName(AppLocalizations l10n, EqualizerPreset preset) {
  return switch (preset) {
    EqualizerPreset.normal => l10n.equalizerPresetNormal,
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

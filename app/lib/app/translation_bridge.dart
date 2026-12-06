import 'dart:async';

import 'package:alloy/features/player/presentation/lyrics_notifier.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps the lyrics translation preferences and the persisted settings equal.
///
/// The lyrics sheet edits the in-memory preferences, the settings screen edits
/// the stored settings; this provider is the one place that copies one into the
/// other, so neither feature imports the other's presentation layer. Each side
/// only writes when the value differs, so the two listeners settle instead of
/// bouncing forever.
final translationBridgeProvider = Provider<void>((ref) {
  void applySettings() {
    final settings = ref.read(settingsProvider);
    final preferences = ref.read(lyricsPreferencesProvider);
    if (preferences.translate != settings.autoTranslateLyrics) {
      ref
          .read(lyricsPreferencesProvider.notifier)
          .setTranslate(settings.autoTranslateLyrics);
    }
    final language = settings.translationLanguage;
    if ((preferences.translationLanguage ?? '') != language) {
      ref
          .read(lyricsPreferencesProvider.notifier)
          .setTranslationLanguage(language.isEmpty ? null : language);
    }
  }

  void applyPreferences() {
    final preferences = ref.read(lyricsPreferencesProvider);
    final settings = ref.read(settingsProvider);
    if (settings.autoTranslateLyrics != preferences.translate) {
      unawaited(
        ref
            .read(settingsProvider.notifier)
            .setAutoTranslateLyrics(preferences.translate),
      );
    }
    final language = preferences.translationLanguage ?? '';
    if (settings.translationLanguage != language) {
      unawaited(
        ref.read(settingsProvider.notifier).setTranslationLanguage(language),
      );
    }
  }

  ref
    ..listen(settingsProvider, (_, _) => applySettings(), fireImmediately: true)
    ..listen(lyricsPreferencesProvider, (_, _) => applyPreferences());
});

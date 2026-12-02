import 'package:alloy/features/player/presentation/lyrics_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the lyrics options of the player.
///
/// Opened from the player header; the switches apply to the whole app, not only
/// to the current track.
Future<void> showLyricsOptionsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (context) => const _LyricsOptionsSheet(),
  );
}

class _LyricsOptionsSheet extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final preferences = ref.watch(lyricsPreferencesProvider);
    final options = ref.read(lyricsPreferencesProvider.notifier);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.md),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.lg,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: Text(l10n.lyricsOptions, style: AppTextStyles.title),
            ),
            _LyricsToggle(
              title: l10n.searchSyncedLyrics,
              subtitle: l10n.searchSyncedLyricsDescription,
              value: preferences.searchSynced,
              onChanged: options.setSearchSynced,
            ),
            _LyricsToggle(
              title: l10n.translateLyrics,
              subtitle: l10n.translateLyricsDescription,
              value: preferences.translate,
              onChanged: options.setTranslate,
            ),
          ],
        ),
      ),
    );
  }
}

/// Lyrics option with its explanation and the switch that turns it on or off.
class _LyricsToggle extends StatelessWidget {
  const new({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.page,
          vertical: AppSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.trackTitle.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle,
                    style: AppTextStyles.trackArtist.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: AppColors.onAccent,
              activeTrackColor: accent,
              inactiveThumbColor: AppColors.textMuted,
              inactiveTrackColor: AppColors.outline,
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Secondary actions of the now-playing screen.
///
/// Only actions the app can actually run are listed. Favorites, lyrics and the
/// sleep timer are not built yet, so they are not rendered.
class NowPlayingOverflowMenu extends StatelessWidget {
  /// Creates the menu; an entry is drawn for every callback that is given.
  const new({required this.onStop, this.onEqualizer, super.key});

  /// Stops playback.
  final VoidCallback onStop;

  /// Opens the equalizer; hidden while null.
  final VoidCallback? onEqualizer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;

    return PopupMenuButton<_NowPlayingAction>(
      icon: Icon(context.icons.more),
      tooltip: l10n.moreOptions,
      onSelected: (action) {
        switch (action) {
          case _NowPlayingAction.stop:
            onStop();
          case _NowPlayingAction.equalizer:
            onEqualizer?.call();
        }
      },
      itemBuilder: (context) => [
        if (onEqualizer != null)
          PopupMenuItem(
            value: _NowPlayingAction.equalizer,
            child: Row(
              children: [
                Icon(context.icons.equalizer, size: 18, color: accent),
                const SizedBox(width: AppSpacing.sm),
                Text(l10n.equalizerSection),
              ],
            ),
          ),
        PopupMenuItem(
          value: _NowPlayingAction.stop,
          child: Row(
            children: [
              Icon(context.icons.stop, size: 18, color: accent),
              const SizedBox(width: AppSpacing.sm),
              Text(l10n.stopPlayback),
            ],
          ),
        ),
      ],
    );
  }
}

enum _NowPlayingAction { stop, equalizer }

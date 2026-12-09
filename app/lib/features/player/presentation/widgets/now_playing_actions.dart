import 'package:alloy/features/player/presentation/widgets/overflow_menu.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom action row of the now-playing screen.
///
/// Actions without a callback are drawn disabled, so the row keeps the same
/// shape as the design while missing features stay unreachable.
class NowPlayingActions extends StatelessWidget {
  /// Creates the row.
  const new({
    required this.actions,
    required this.isFavorite,
    required this.onAction,
    required this.accent,
    this.lyricsSelected = false,
    this.onShare,
    this.onLyrics,
    this.onQueue,
    super.key,
  });

  /// Entries of the overflow menu, top to bottom.
  final List<NowPlayingMenuAction> actions;

  /// Whether the loaded track is a favorite; picks the menu label and glyph.
  final bool isFavorite;

  /// Called with the action chosen in the overflow menu.
  final ValueChanged<NowPlayingMenuAction> onAction;

  /// Shares the current track.
  final VoidCallback? onShare;

  /// Toggles the lyrics view of the current track.
  final VoidCallback? onLyrics;

  /// Whether the lyrics view is open.
  final bool lyricsSelected;

  /// Opens the playback queue.
  final VoidCallback? onQueue;

  /// Color for the show lyrics icon
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Row(
      children: [
        _Action(
          icon: context.icons.share,
          tooltip: l10n.share,
          onPressed: onShare,
        ),
        _Action(
          icon: context.icons.queue,
          tooltip: l10n.queue,
          onPressed: onQueue,
        ),
        _Action(
          icon: context.icons.lyrics,
          tooltip: l10n.lyrics,
          onPressed: onLyrics,
          selected: lyricsSelected,
          accent: accent,
        ),

        Expanded(
          child: Center(
            child: IconTheme.merge(
              data: const IconThemeData(color: AppColors.textSecondary),
              child: NowPlayingOverflowMenu(
                actions: actions,
                isFavorite: isFavorite,
                onAction: onAction,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One slot of the row, sized so the four actions share the width evenly.
class _Action extends StatelessWidget {
  const new({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.selected = false,
    this.accent,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool selected;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: IconButton(
          onPressed: onPressed,
          tooltip: tooltip,
          icon: Icon(icon),
          iconSize: AppSpacing.xl,
          isSelected: selected ? true : null,
          style: ButtonStyle(
            foregroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.disabled)) {
                return AppColors.textMuted;
              }
              if (states.contains(WidgetState.selected)) {
                return accent ?? Theme.of(context).colorScheme.primary;
              }
              return AppColors.textSecondary;
            }),
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              return states.contains(WidgetState.selected)
                  ? AppColors.surfaceHigh
                  : Colors.transparent;
            }),
            shape: const WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(AppRadii.sm)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

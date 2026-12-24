import 'dart:async';

import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/features/library/presentation/playlist_dialogs.dart';
import 'package:alloy/features/library/presentation/playlists_notifier.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Playlists tab of the library: favorites first, then the custom lists.
class PlaylistsList extends ConsumerWidget {
  /// Creates the tab. Rows call [onOpen] when a playlist is picked.
  const new({required this.controller, this.onOpen, super.key});

  /// Opens a playlist; when null rows are not tappable yet.
  final ValueChanged<Playlist>? onOpen;

  /// Scroll controller wired by the caller's scrollbar.
  final ScrollController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playlists = ref.watch(playlistsProvider);
    final sorted = ref.watch(sortedPlaylistsProvider);

    return switch (playlists) {
      AsyncValue(hasError: true) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.error,
              style: AppTextStyles.title.copyWith(color: AppColors.error),
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton.icon(
              onPressed: () => ref.invalidate(playlistsProvider),
              icon: Icon(context.icons.refresh),
              label: Text(l10n.retry),
            ),
          ],
        ),
      ),
      AsyncValue(hasValue: true) => _body(context, sorted),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _body(BuildContext context, List<Playlist> playlists) {
    final l10n = AppLocalizations.of(context);

    return ListView(
      controller: controller,
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.md,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: AppChoiceChip(
              label: l10n.createPlaylist,
              icon: context.icons.add,
              selected: false,
              onTap: () => unawaited(showCreatePlaylistDialog(context)),
            ),
          ),
        ),
        if (playlists.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xxl),
            child: Center(
              child: Text(
                l10n.playlistsEmpty,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          )
        else
          for (final playlist in playlists)
            _PlaylistRow(playlist: playlist, onOpen: onOpen),
      ],
    );
  }
}

class _PlaylistRow extends StatelessWidget {
  const new({required this.playlist, this.onOpen});

  final Playlist playlist;
  final ValueChanged<Playlist>? onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final favorites = playlist.kind == PlaylistKind.favorites;
    final name = favorites ? l10n.favorites : playlist.name;

    return InkWell(
      onTap: onOpen == null ? null : () => onOpen!(playlist),
      splashFactory: NoSplash.splashFactory,
      child: SizedBox(
        height: AppSizing.trackRow,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Row(
            children: [
              _PlaylistCover(
                favorites: favorites,
                artworkRef: playlist.artworkRef,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        if (favorites) ...[
                          Icon(
                            context.icons.favoriteFilled,
                            size: 14,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.trackTitle.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      l10n.trackCount(playlist.trackCount),
                      style: AppTextStyles.trackArtist.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (!favorites)
                PopupMenuButton<_PlaylistAction>(
                  icon: Icon(context.icons.more),
                  tooltip: l10n.moreOptions,
                  onSelected: (action) {
                    switch (action) {
                      case _PlaylistAction.rename:
                        unawaited(showRenamePlaylistDialog(context, playlist));
                      case _PlaylistAction.delete:
                        unawaited(showDeletePlaylistDialog(context, playlist));
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: _PlaylistAction.rename,
                      child: Row(
                        children: [
                          Icon(
                            context.icons.edit,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(l10n.renamePlaylist),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: _PlaylistAction.delete,
                      child: Row(
                        children: [
                          Icon(
                            context.icons.delete,
                            size: 18,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(l10n.deletePlaylist),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaylistCover extends StatelessWidget {
  const new({required this.favorites, this.artworkRef});

  final bool favorites;
  final ArtworkRef? artworkRef;

  @override
  Widget build(BuildContext context) {
    final artwork = artworkRef;
    if (artwork != null) {
      return ArtworkImage(artworkRef: artwork);
    }

    final accent = Theme.of(context).colorScheme.primary;

    return Container(
      width: AppSizing.coverRow,
      height: AppSizing.coverRow,
      decoration: const BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: AppRadii.artwork,
      ),
      child: Icon(
        favorites ? context.icons.favoriteFilled : context.icons.track,
        color: favorites ? accent : AppColors.textMuted,
        size: 22,
      ),
    );
  }
}

enum _PlaylistAction { rename, delete }

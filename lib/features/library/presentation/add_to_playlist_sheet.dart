import 'dart:async';

import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/playlists_notifier.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the sheet that adds [track] to the custom playlists.
Future<void> showAddToPlaylistSheet(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (context) => AddToPlaylistSheet(track: track),
  );
}

/// Sheet with the custom lists, their membership and a field to create one.
class AddToPlaylistSheet extends ConsumerStatefulWidget {
  /// Creates the sheet for [track].
  const new({required this.track, super.key});

  /// Track to add or remove from the lists.
  final Track track;

  @override
  ConsumerState<AddToPlaylistSheet> createState() => _AddToPlaylistSheetState();
}

class _AddToPlaylistSheetState extends ConsumerState<AddToPlaylistSheet> {
  final _name = TextEditingController();
  bool _creating = false;
  bool _failed = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty || _creating) return;
    setState(() {
      _creating = true;
      _failed = false;
    });
    final result = await ref
        .read(playlistsProvider.notifier)
        .createWithTrack(name, widget.track.id);
    if (!mounted) return;
    if (result.isErr) {
      setState(() {
        _creating = false;
        _failed = true;
      });
      return;
    }
    _name.clear();
    setState(() => _creating = false);
  }

  void _toggle(Playlist playlist, bool member) {
    unawaited(
      ref
          .read(playlistsProvider.notifier)
          .setMembership(playlist.id, widget.track.id, member: member),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final playlists = ref.watch(playlistsProvider).value ?? const <Playlist>[];
    final custom = [
      for (final playlist in playlists)
        if (playlist.kind == PlaylistKind.custom) playlist,
    ];
    final memberships =
        ref.watch(playlistMembershipsProvider(widget.track.id)).value ??
        const <String>{};
    final canCreate = _name.text.trim().isNotEmpty && !_creating;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              Text(l10n.addToPlaylist, style: AppTextStyles.title),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _name,
                      enabled: !_creating,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => setState(() => _failed = false),
                      onSubmitted: (_) => _create(),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: l10n.newPlaylistName,
                        errorText: _failed ? l10n.error : null,
                        border: const OutlineInputBorder(
                          borderRadius: AppRadii.card,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton.filled(
                    onPressed: canCreate ? _create : null,
                    tooltip: l10n.createPlaylist,
                    icon: Icon(context.icons.add),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              if (custom.isEmpty)
                Text(
                  l10n.playlistsEmpty,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                )
              else
                for (final playlist in custom)
                  _PlaylistCheckRow(
                    playlist: playlist,
                    checked: memberships.contains(playlist.id),
                    onChanged: (member) => _toggle(playlist, member),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaylistCheckRow extends StatelessWidget {
  const new({
    required this.playlist,
    required this.checked,
    required this.onChanged,
  });

  final Playlist playlist;
  final bool checked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!checked),
      borderRadius: AppRadii.card,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: [
            Checkbox(
              value: checked,
              onChanged: (value) => onChanged(value ?? !checked),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                playlist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

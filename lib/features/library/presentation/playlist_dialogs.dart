import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/presentation/playlists_notifier.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a name and creates a custom playlist.
Future<void> showCreatePlaylistDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => _PlaylistNameDialog(
      title: AppLocalizations.of(context).createPlaylist,
      onSubmit: (ref, name) async {
        final result = await ref.read(playlistsProvider.notifier).create(name);
        return switch (result) {
          Ok() => const Ok<void>(null),
          Err(:final failure) => Err<void>(failure),
        };
      },
    ),
  );
}

/// Asks for a new name and renames [playlist].
Future<void> showRenamePlaylistDialog(BuildContext context, Playlist playlist) {
  return showDialog<void>(
    context: context,
    builder: (context) => _PlaylistNameDialog(
      title: AppLocalizations.of(context).renamePlaylist,
      initialName: playlist.name,
      onSubmit: (ref, name) =>
          ref.read(playlistsProvider.notifier).rename(playlist.id, name),
    ),
  );
}

/// Asks for confirmation and deletes [playlist].
Future<void> showDeletePlaylistDialog(BuildContext context, Playlist playlist) {
  return showDialog<void>(
    context: context,
    builder: (context) => _DeletePlaylistDialog(playlist: playlist),
  );
}

/// The dialog lives in its own route; read the notifier from the dialog's own
/// [WidgetRef] so it belongs to the app scope.
class _PlaylistNameDialog extends ConsumerStatefulWidget {
  const new({
    required this.title,
    required this.onSubmit,
    this.initialName = '',
  });

  final String title;
  final String initialName;
  final Future<Result<void>> Function(WidgetRef ref, String name) onSubmit;

  @override
  ConsumerState<_PlaylistNameDialog> createState() =>
      _PlaylistNameDialogState();
}

class _PlaylistNameDialogState extends ConsumerState<_PlaylistNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _controller.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    final result = await widget.onSubmit(ref, name);
    if (!mounted) return;
    if (result.isErr) {
      setState(() {
        _saving = false;
        _failed = true;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canSave = _controller.text.trim().isNotEmpty && !_saving;

    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        enabled: !_saving,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() => _failed = false),
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          labelText: l10n.playlistName,
          errorText: _failed ? l10n.error : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: canSave ? _save : null, child: Text(l10n.save)),
      ],
    );
  }
}

class _DeletePlaylistDialog extends ConsumerStatefulWidget {
  const new({required this.playlist});

  final Playlist playlist;

  @override
  ConsumerState<_DeletePlaylistDialog> createState() =>
      _DeletePlaylistDialogState();
}

class _DeletePlaylistDialogState extends ConsumerState<_DeletePlaylistDialog> {
  bool _deleting = false;
  bool _failed = false;

  Future<void> _delete() async {
    if (_deleting) return;
    setState(() {
      _deleting = true;
      _failed = false;
    });
    final result = await ref
        .read(playlistsProvider.notifier)
        .delete(widget.playlist.id);
    if (!mounted) return;
    if (result.isErr) {
      setState(() {
        _deleting = false;
        _failed = true;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(l10n.deletePlaylist),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.deletePlaylistConfirm(widget.playlist.name),
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          if (_failed) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.error,
              style: AppTextStyles.body.copyWith(color: AppColors.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _deleting ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _deleting ? null : _delete,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: AppColors.onAccent,
          ),
          child: Text(l10n.delete),
        ),
      ],
    );
  }
}

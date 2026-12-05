import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the sheet that edits the metadata of [track].
Future<void> showTrackEditSheet(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (context) => TrackEditSheet(track: track),
  );
}

/// Sheet with the fields the listener can change on a track.
///
/// Empty artist, album or track number clear the value instead of storing a
/// blank string, and the title is required.
class TrackEditSheet extends ConsumerStatefulWidget {
  /// Creates the sheet for [track].
  const new({required this.track, super.key});

  /// Track whose metadata is edited.
  final Track track;

  @override
  ConsumerState<TrackEditSheet> createState() => _TrackEditSheetState();
}

class _TrackEditSheetState extends ConsumerState<TrackEditSheet> {
  late final _title = TextEditingController(text: widget.track.title);
  late final _artist = TextEditingController(text: widget.track.artist ?? '');
  late final _album = TextEditingController(text: widget.track.album ?? '');
  late final _trackNumber = TextEditingController(
    text: widget.track.trackNumber?.toString() ?? '',
  );
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    _album.dispose();
    _trackNumber.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty || _saving) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    final updated = widget.track.copyWith(
      title: title,
      artist: _optional(_artist.text),
      album: _optional(_album.text),
      trackNumber: int.tryParse(_trackNumber.text.trim()),
    );
    final result = await ref
        .read(libraryRepositoryProvider)
        .updateTrack(updated);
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

  /// Clears a field that was emptied; trims everything else.
  String? _optional(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Typing clears a previous failure and refreshes the save state.
  void _changed(String _) => setState(() => _failed = false);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canSave = _title.text.trim().isNotEmpty && !_saving;

    return Padding(
      // Keeps the fields above the keyboard while it is open.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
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
              Text(l10n.editTrack, style: AppTextStyles.title),
              const SizedBox(height: AppSpacing.lg),
              _Field(
                controller: _title,
                label: l10n.trackTitle,
                enabled: !_saving,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                onChanged: _changed,
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: AppSpacing.md),
              _Field(
                controller: _artist,
                label: l10n.trackArtist,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                onChanged: _changed,
              ),
              const SizedBox(height: AppSpacing.md),
              _Field(
                controller: _album,
                label: l10n.trackAlbum,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                onChanged: _changed,
              ),
              const SizedBox(height: AppSpacing.md),
              _Field(
                controller: _trackNumber,
                label: l10n.trackNumber,
                enabled: !_saving,
                keyboardType: TextInputType.number,
                onChanged: _changed,
                onSubmitted: (_) => _save(),
              ),
              if (_failed) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.error,
                  style: AppTextStyles.body.copyWith(color: AppColors.error),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FilledButton(
                    onPressed: canSave ? _save : null,
                    child: Text(l10n.save),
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

/// One labeled text field of the sheet.
class _Field extends StatelessWidget {
  const new({
    required this.controller,
    required this.label,
    required this.enabled,
    required this.onChanged,
    this.autofocus = false,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      autofocus: autofocus,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      textInputAction: onSubmitted == null
          ? TextInputAction.next
          : TextInputAction.done,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(labelText: label),
    );
  }
}

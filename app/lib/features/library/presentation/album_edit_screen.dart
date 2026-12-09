import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/metadata_edit_field.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Full-screen editor for the editable metadata of an album.
///
/// Albums are derived from the tracks, so saving writes the fields on every
/// track of the album; the audio files and their tags are never rewritten.
class AlbumEditScreen extends ConsumerStatefulWidget {
  /// Creates the editor for [album].
  const new({required this.album, super.key});

  /// Album whose metadata is edited.
  final Album album;

  @override
  ConsumerState<AlbumEditScreen> createState() => _AlbumEditScreenState();
}

class _AlbumEditScreenState extends ConsumerState<AlbumEditScreen> {
  late final TextEditingController _title;
  late final TextEditingController _albumArtist;
  late final TextEditingController _genre;
  late final TextEditingController _year;
  bool _saving = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    // The album model only carries the title and the track artist; the rest of
    // the editable tags are read from the first track of the group.
    final tracks = ref.read(libraryProvider).value ?? const <Track>[];
    final members = albumTracks(tracks, widget.album);
    final first = members.isEmpty ? null : members.first;
    _title = TextEditingController(text: widget.album.title);
    _albumArtist = TextEditingController(text: first?.albumArtist ?? '');
    _genre = TextEditingController(text: first?.genre ?? '');
    _year = TextEditingController(text: first?.year?.toString() ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _albumArtist.dispose();
    _genre.dispose();
    _year.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty || _saving) return;

    // Captured before the await: the screen may be disposed while it runs.
    final repository = ref.read(libraryRepositoryProvider);
    setState(() {
      _saving = true;
      _failed = false;
    });

    final saved = await repository.updateAlbum(
      widget.album,
      title: title,
      albumArtist: _optional(_albumArtist.text),
      genre: _optional(_genre.text),
      year: int.tryParse(_year.text.trim()),
    );
    if (!mounted) return;
    if (saved.isErr) {
      setState(() {
        _saving = false;
        _failed = true;
      });
      return;
    }
    context.pop();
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

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AlloyPageHeader(
                title: l10n.editAlbum,
                leading: IconButton(
                  onPressed: () => context.pop(),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: Icon(context.icons.back, color: AppColors.textPrimary),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MetadataEditField(
                      controller: _title,
                      label: l10n.trackAlbum,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: _changed,
                      onSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    MetadataEditField(
                      controller: _albumArtist,
                      label: l10n.trackAlbumArtist,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.words,
                      onChanged: _changed,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    MetadataEditField(
                      controller: _genre,
                      label: l10n.trackGenre,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.words,
                      onChanged: _changed,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    MetadataEditField(
                      controller: _year,
                      label: l10n.trackYear,
                      enabled: !_saving,
                      keyboardType: TextInputType.number,
                      onChanged: _changed,
                      onSubmitted: (_) => _save(),
                    ),
                    if (_failed) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        l10n.error,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        onPressed: canSave ? _save : null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(
                            AppSpacing.xxl,
                            AppSizing.trackEditSave,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xl,
                          ),
                          textStyle: AppTextStyles.trackTitle,
                        ),
                        child: Text(l10n.save),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

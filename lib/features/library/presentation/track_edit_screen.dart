import 'dart:typed_data';

import 'package:alloy/core/artwork/artwork_providers.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/cover_picker_provider.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Full-screen editor for the metadata of a track.
///
/// Every change stays in the library database: the audio file and its tags are
/// never rewritten. A picked cover follows the same rule and is kept in the
/// app, so it survives a rescan.
class TrackEditScreen extends ConsumerStatefulWidget {
  /// Creates the editor for [track].
  const new({required this.track, super.key});

  /// Track whose metadata is edited.
  final Track track;

  @override
  ConsumerState<TrackEditScreen> createState() => _TrackEditScreenState();
}

class _TrackEditScreenState extends ConsumerState<TrackEditScreen> {
  late final _title = TextEditingController(text: widget.track.title);
  late final _artist = TextEditingController(text: widget.track.artist ?? '');
  late final _album = TextEditingController(text: widget.track.album ?? '');
  late final _albumArtist = TextEditingController(
    text: widget.track.albumArtist ?? '',
  );
  late final _genre = TextEditingController(text: widget.track.genre ?? '');
  late final _year = TextEditingController(
    text: widget.track.year?.toString() ?? '',
  );
  late final _track = TextEditingController(text: _trackText(widget.track));
  late final _disc = TextEditingController(
    text: widget.track.discNumber?.toString() ?? '',
  );

  /// Image picked this session; stored only when the editor saves.
  Uint8List? _pickedCover;
  bool _picking = false;
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    _album.dispose();
    _albumArtist.dispose();
    _genre.dispose();
    _year.dispose();
    _track.dispose();
    _disc.dispose();
    super.dispose();
  }

  Future<void> _changeCover() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final bytes = await ref.read(coverPickerProvider).pickCover();
      if (!mounted) return;
      if (bytes != null) setState(() => _pickedCover = bytes);
    } on Exception {
      if (!mounted) return;
      setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty || _saving) return;

    // Captured before the awaits: the screen may be disposed while they run.
    final repository = ref.read(libraryRepositoryProvider);
    final coverStore = ref.read(trackCoverStoreProvider);
    setState(() {
      _saving = true;
      _failed = false;
    });

    final track = _trackParts();
    final saved = await repository.updateTrack(
      widget.track.copyWith(
        title: title,
        artist: _optional(_artist.text),
        album: _optional(_album.text),
        albumArtist: _optional(_albumArtist.text),
        genre: _optional(_genre.text),
        year: int.tryParse(_year.text.trim()),
        trackNumber: track.number,
        trackTotal: track.total,
        discNumber: int.tryParse(_disc.text.trim()),
      ),
    );
    if (!mounted) return;
    if (saved.isErr) {
      _fail();
      return;
    }

    final picked = _pickedCover;
    if (picked != null) {
      final coverRef = await coverStore.save(picked);
      final coverSaved = await repository.setTrackCover(
        widget.track.id,
        coverRef,
      );
      if (!mounted) return;
      if (coverSaved.isErr) {
        _fail();
        return;
      }
    }

    if (!mounted) return;
    context.pop();
  }

  void _fail() {
    setState(() {
      _saving = false;
      _failed = true;
    });
  }

  /// Clears a field that was emptied; trims everything else.
  String? _optional(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Splits the track field, written as `number` or `number/total`.
  ({int? number, int? total}) _trackParts() {
    final parts = _track.text.split('/');
    return (
      number: int.tryParse(parts.first.trim()),
      total: parts.length > 1 ? int.tryParse(parts[1].trim()) : null,
    );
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
                title: l10n.editTrack,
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
                    _CoverRow(
                      track: widget.track,
                      pickedCover: _pickedCover,
                      picking: _picking,
                      onPick: _changeCover,
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    _EditField(
                      controller: _title,
                      label: l10n.trackTitle,
                      enabled: !_saving,
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: _changed,
                      onSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _EditField(
                      controller: _artist,
                      label: l10n.trackArtist,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.words,
                      onChanged: _changed,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _EditField(
                      controller: _album,
                      label: l10n.trackAlbum,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.words,
                      onChanged: _changed,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _EditField(
                      controller: _albumArtist,
                      label: l10n.trackAlbumArtist,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.words,
                      onChanged: _changed,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _EditField(
                      controller: _genre,
                      label: l10n.trackGenre,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.words,
                      onChanged: _changed,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: _EditField(
                            controller: _year,
                            label: l10n.trackYear,
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            onChanged: _changed,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          flex: 2,
                          child: _EditField(
                            controller: _track,
                            label: l10n.trackNumber,
                            enabled: !_saving,
                            onChanged: _changed,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          flex: 2,
                          child: _EditField(
                            controller: _disc,
                            label: l10n.trackDisc,
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            onChanged: _changed,
                            onSubmitted: (_) => _save(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      widget.track.sourceItemId,
                      style: AppTextStyles.trackArtist.copyWith(
                        color: AppColors.textMuted,
                      ),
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

/// Cover thumbnail, explanation and the action that picks another image.
class _CoverRow extends StatelessWidget {
  const new({
    required this.track,
    required this.pickedCover,
    required this.picking,
    required this.onPick,
  });

  final Track track;
  final Uint8List? pickedCover;
  final bool picking;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final picked = pickedCover;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: AppSizing.trackEditCover,
          height: AppSizing.trackEditCover,
          child: ClipRRect(
            borderRadius: AppRadii.artwork,
            child: picked == null
                ? ArtworkImage(
                    artworkRef: track.artworkRef,
                    size: AppSizing.trackEditCover,
                  )
                : Image.memory(
                    picked,
                    width: AppSizing.trackEditCover,
                    height: AppSizing.trackEditCover,
                    fit: BoxFit.cover,
                  ),
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.trackCover, style: AppTextStyles.trackTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.trackCoverHint,
                style: AppTextStyles.trackArtist.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: picking ? null : onPick,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: Theme.of(context).colorScheme.primary,
                  textStyle: AppTextStyles.trackTitle,
                ),
                child: Text(l10n.trackCoverChange),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One outlined field of the editor.
class _EditField extends StatelessWidget {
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
      style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
      ),
    );
  }
}

/// Track field text for [track], as `number` or `number/total`.
String _trackText(Track track) {
  final number = track.trackNumber;
  if (number == null) return '';
  final total = track.trackTotal;
  return total == null ? '$number' : '$number/$total';
}

import 'package:alloy/features/library/domain/artist.dart';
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

/// Full-screen editor for the name of an artist.
///
/// Artists are derived from the tracks, so saving renames the artist on every
/// track credited to it; the audio files and their tags are never rewritten.
class ArtistEditScreen extends ConsumerStatefulWidget {
  /// Creates the editor for [artist].
  const new({required this.artist, super.key});

  /// Artist whose name is edited.
  final Artist artist;

  @override
  ConsumerState<ArtistEditScreen> createState() => _ArtistEditScreenState();
}

class _ArtistEditScreenState extends ConsumerState<ArtistEditScreen> {
  late final _name = TextEditingController(text: widget.artist.name);
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty || _saving) return;

    // Captured before the await: the screen may be disposed while it runs.
    final repository = ref.read(libraryRepositoryProvider);
    setState(() {
      _saving = true;
      _failed = false;
    });

    final saved = await repository.updateArtist(widget.artist, name);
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canSave = _name.text.trim().isNotEmpty && !_saving;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AlloyPageHeader(
                title: l10n.editArtist,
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
                      controller: _name,
                      label: l10n.trackArtist,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.words,
                      onChanged: (_) => setState(() => _failed = false),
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

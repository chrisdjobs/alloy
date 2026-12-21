import 'dart:async';

import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/features/downloader/presentation/downloader_notifier.dart';
import 'package:alloy/features/downloader/presentation/downloader_state.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/models/download_result.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Lossless downloader: paste a resolved FLAC URL, its cover and its synced
/// lyrics, and save the file with its tags embedded.
class DownloaderScreen extends ConsumerStatefulWidget {
  /// Creates the screen.
  const new({super.key});

  @override
  ConsumerState<DownloaderScreen> createState() => _DownloaderScreenState();
}

class _DownloaderScreenState extends ConsumerState<DownloaderScreen> {
  final _audioUrl = TextEditingController();
  final _coverUrl = TextEditingController();
  final _lyrics = TextEditingController();
  final _title = TextEditingController();
  final _artist = TextEditingController();
  final _album = TextEditingController();
  final _trackNumber = TextEditingController();
  final _date = TextEditingController();
  final _genre = TextEditingController();

  @override
  void dispose() {
    for (final controller in [
      _audioUrl,
      _coverUrl,
      _lyrics,
      _title,
      _artist,
      _album,
      _trackNumber,
      _date,
      _genre,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _start() {
    final l10n = AppLocalizations.of(context);
    final audioUrl = _audioUrl.text.trim();
    if (audioUrl.isEmpty) {
      unawaited(
        AppToast.of(context, ref).show(l10n.downloaderAudioUrlRequired),
      );
      return;
    }
    final tags = <String, String>{
      'TITLE': _title.text.trim(),
      'ARTIST': _artist.text.trim(),
      'ALBUM': _album.text.trim(),
      'TRACKNUMBER': _trackNumber.text.trim(),
      'DATE': _date.text.trim(),
      'GENRE': _genre.text.trim(),
    }..removeWhere((_, value) => value.isEmpty);
    unawaited(
      ref
          .read(downloaderProvider.notifier)
          .download(
            audioUrl: audioUrl,
            coverUrl: _coverUrl.text.trim(),
            lrcContent: _lyrics.text,
            tags: tags,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(downloaderProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();

    ref.listen(downloaderProvider.select((value) => value.result), (
      previous,
      next,
    ) {
      if (next == null || identical(previous, next)) return;
      final toast = AppToast.of(context, ref);
      unawaited(
        toast.show(
          next.success ? l10n.downloaderSuccess : l10n.downloaderFailed,
        ),
      );
    });

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          AlloyPageHeader(title: l10n.downloaderTitle),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  child: Text(
                    l10n.downloaderIntro,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _SectionTitle(l10n.downloaderSourceSection),
                _FormField(
                  controller: _audioUrl,
                  label: l10n.downloaderAudioUrl,
                  hint: l10n.downloaderAudioUrlHint,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                ),
                _FormField(
                  controller: _coverUrl,
                  label: l10n.downloaderCoverUrl,
                  hint: l10n.downloaderCoverUrlHint,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                ),
                _FormField(
                  controller: _lyrics,
                  label: l10n.downloaderLyrics,
                  hint: l10n.downloaderLyricsHint,
                  minLines: 4,
                  maxLines: 8,
                  keyboardType: TextInputType.multiline,
                  autocorrect: false,
                ),
                _SectionTitle(l10n.downloaderTagsSection),
                _FormField(controller: _title, label: l10n.downloaderTagTitle),
                _FormField(
                  controller: _artist,
                  label: l10n.downloaderTagArtist,
                ),
                _FormField(controller: _album, label: l10n.downloaderTagAlbum),
                _FormField(
                  controller: _trackNumber,
                  label: l10n.downloaderTagTrackNumber,
                  keyboardType: TextInputType.number,
                ),
                _FormField(
                  controller: _date,
                  label: l10n.downloaderTagDate,
                  keyboardType: TextInputType.datetime,
                ),
                _FormField(controller: _genre, label: l10n.downloaderTagGenre),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.lg,
                    AppSpacing.page,
                    0,
                  ),
                  child: FilledButton.icon(
                    onPressed: state.downloading ? null : _start,
                    icon: Icon(context.icons.downloader),
                    label: Text(l10n.downloaderAction),
                  ),
                ),
                if (state.downloading) _Progress(state: state, locale: locale),
                if (state.result case final result?)
                  _ResultCard(result: result),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Section heading inside the form.
class _SectionTitle extends StatelessWidget {
  const new(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.sm,
      ),
      child: Text(title, style: AppTextStyles.title),
    );
  }
}

/// Labelled text field of the form.
class _FormField extends StatelessWidget {
  const new({
    required this.controller,
    required this.label,
    this.hint,
    this.minLines = 1,
    this.maxLines = 1,
    this.keyboardType,
    this.autocorrect = true,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final int minLines;
  final int maxLines;
  final TextInputType? keyboardType;
  final bool autocorrect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.md,
      ),
      child: TextField(
        controller: controller,
        minLines: minLines,
        maxLines: maxLines,
        keyboardType: keyboardType,
        autocorrect: autocorrect,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          isDense: true,
          border: const OutlineInputBorder(borderRadius: AppRadii.card),
        ),
      ),
    );
  }
}

/// Download progress bar and the bytes received so far.
class _Progress extends StatelessWidget {
  const new({required this.state, required this.locale});

  final DownloaderState state;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = state.total > 0
        ? formatBytes(state.total, locale: locale)
        : '—';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(
            value: state.total > 0 ? state.received / state.total : null,
            borderRadius: AppRadii.pill,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.downloaderProgress(
              formatBytes(state.received, locale: locale),
              total,
            ),
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Outcome of the last download: saved path, warnings or the failure reason.
class _ResultCard extends StatelessWidget {
  const new({required this.result});

  final DownloadResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final success = result.success;
    final color = success ? AppColors.accent : AppColors.error;
    final path = result.filePath;
    final size = result.fileSizeBytes;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        0,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadii.card,
          border: Border.all(color: AppColors.outline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    success ? context.icons.check : context.icons.error,
                    color: color,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      success ? l10n.downloaderSuccess : l10n.downloaderFailed,
                      style: AppTextStyles.trackTitle.copyWith(color: color),
                    ),
                  ),
                ],
              ),
              if (!success) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _failureText(l10n, result.failureKind),
                  style: AppTextStyles.body,
                ),
                if (result.errorMessage case final message?) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    message,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
              if (path != null) ...[
                const SizedBox(height: AppSpacing.sm),
                SelectableText(
                  l10n.downloaderSavedTo(path),
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (size != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.downloaderFileSize(formatBytes(size, locale: locale)),
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              for (final warning in result.warnings) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _warningText(l10n, warning),
                  style: AppTextStyles.body.copyWith(color: AppColors.accent),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _failureText(AppLocalizations l10n, DownloadFailureKind? kind) {
  return switch (kind) {
    DownloadFailureKind.network => l10n.downloaderErrorNetwork,
    DownloadFailureKind.notFlac => l10n.downloaderErrorNotFlac,
    DownloadFailureKind.fileSystem => l10n.downloaderErrorFileSystem,
    DownloadFailureKind.invalidInput => l10n.downloaderErrorInvalidInput,
    DownloadFailureKind.unknown || null => l10n.downloaderErrorUnknown,
  };
}

String _warningText(AppLocalizations l10n, DownloadWarning warning) {
  return switch (warning) {
    DownloadWarning.coverSkipped => l10n.downloaderWarningCover,
    DownloadWarning.lyricsSkipped => l10n.downloaderWarningLyrics,
    DownloadWarning.metadataFailed => l10n.downloaderWarningMetadata,
  };
}

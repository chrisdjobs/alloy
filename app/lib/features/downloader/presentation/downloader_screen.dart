import 'dart:async';

import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:alloy/features/downloader/presentation/downloader_notifier.dart';
import 'package:alloy/features/downloader/presentation/downloader_state.dart';
import 'package:alloy/features/downloader/presentation/widgets/downloader_album_sheet.dart';
import 'package:alloy/features/downloader/presentation/widgets/downloader_menu_sheet.dart';
import 'package:alloy/features/downloader/presentation/widgets/downloader_result_rows.dart';
import 'package:alloy/features/downloader/presentation/widgets/downloader_status.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/models/download_result.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:alloy/shared/widgets/retry_message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Search-based downloader: find a song or album and save it as FLAC or a
/// native 320 kbps MP3 (no transcoding) with its tags, cover and synced lyrics.
class DownloaderScreen extends ConsumerStatefulWidget {
  /// Creates the screen.
  const new({super.key});

  @override
  ConsumerState<DownloaderScreen> createState() => _DownloaderScreenState();
}

class _DownloaderScreenState extends ConsumerState<DownloaderScreen> {
  static const _debounceDelay = Duration(milliseconds: 450);
  final _query = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    // The notifier outlives the screen, so a rebuilt tab keeps the last query.
    _query.text = ref.read(downloaderProvider).query;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      unawaited(ref.read(downloaderProvider.notifier).search(''));
      return;
    }
    _debounce = Timer(_debounceDelay, () {
      unawaited(ref.read(downloaderProvider.notifier).search(trimmed));
    });
  }

  void _submit(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    FocusScope.of(context).unfocus();
    unawaited(ref.read(downloaderProvider.notifier).search(trimmed));
  }

  void _clear() {
    _debounce?.cancel();
    _query.clear();
    setState(() {});
    unawaited(ref.read(downloaderProvider.notifier).search(''));
  }

  void _retry() {
    unawaited(
      ref
          .read(downloaderProvider.notifier)
          .search(ref.read(downloaderProvider).query),
    );
  }

  void _downloadTrack(DownloadTrack track) {
    unawaited(ref.read(downloaderProvider.notifier).downloadTrack(track));
  }

  void _downloadAlbum(DownloadAlbum album) {
    unawaited(ref.read(downloaderProvider.notifier).downloadAlbum(album));
  }

  void _cancelDownload() {
    ref.read(downloaderProvider.notifier).cancelDownload();
  }

  void _retryOutcome(DownloadOutcome outcome) {
    unawaited(ref.read(downloaderProvider.notifier).retryTrack(outcome));
  }

  void _openMenu() {
    unawaited(
      showDownloaderMenuSheet(
        context,
        onDownloadFolder: () {
          if (!mounted) return;
          // `go` builds the settings branch stack, so Back walks back to the
          // settings root instead of landing on the downloader.
          context.go('/settings/storage');
        },
      ),
    );
  }

  void _openAlbum(DownloadAlbum album, {required bool enabled}) {
    unawaited(
      showDownloaderAlbumSheet(
        context,
        album: album,
        enabled: enabled,
        onDownloadTrack: _downloadTrack,
        onDownloadAlbum: _downloadAlbum,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(downloaderProvider);

    ref.listen(downloaderProvider.select((value) => value.results), (
      previous,
      next,
    ) {
      if (next.isEmpty || identical(previous, next)) return;
      // Retrying a track replaces one outcome of the batch; the message follows
      // the retried track, not the rest of the batch.
      final previousResults = previous ?? const <DownloadOutcome>[];
      final replaced = previousResults.length == next.length
          ? next.where((outcome) => !previousResults.contains(outcome)).toList()
          : const <DownloadOutcome>[];
      final outcomes = replaced.length == 1 ? replaced : next;
      final allSucceeded = outcomes.every((outcome) => outcome.result.success);
      final anyCancelled = outcomes.any(
        (outcome) =>
            outcome.result.failureKind == DownloadFailureKind.cancelled,
      );
      final message = allSucceeded
          ? l10n.downloaderSuccess
          : anyCancelled
          ? l10n.downloaderCancelled
          : l10n.downloaderFailed;
      unawaited(AppToast.of(context, ref).show(message));
    });

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AlloyPageHeader(
            title: l10n.downloaderTitle,
            actions: [
              IconButton(
                onPressed: _openMenu,
                tooltip: l10n.moreOptions,
                icon: Icon(context.icons.more),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: TextField(
              controller: _query,
              textInputAction: TextInputAction.search,
              onChanged: _onQueryChanged,
              onSubmitted: _submit,
              style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: AppColors.surface,
                hintText: l10n.downloaderSearchHint,
                hintStyle: AppTextStyles.body.copyWith(
                  color: AppColors.textMuted,
                ),
                prefixIcon: Icon(
                  context.icons.search,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                suffixIcon: _query.text.trim().isEmpty
                    ? null
                    : IconButton(
                        onPressed: _clear,
                        tooltip: l10n.close,
                        icon: Icon(
                          context.icons.close,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                      ),
                border: const OutlineInputBorder(
                  borderRadius: AppRadii.card,
                  borderSide: BorderSide(color: AppColors.outline),
                ),
                enabledBorder: const OutlineInputBorder(
                  borderRadius: AppRadii.card,
                  borderSide: BorderSide(color: AppColors.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: AppRadii.card,
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(child: _body(context, state)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, DownloaderState state) {
    final l10n = AppLocalizations.of(context);
    final enabled = !state.downloading;

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        if (state.downloading)
          DownloaderProgressPanel(state: state, onCancel: _cancelDownload),
        if (!state.downloading && state.results.isNotEmpty)
          DownloaderResultCard(
            outcomes: state.results,
            onRetry: enabled ? _retryOutcome : null,
          ),
        ...state.search.when<List<Widget>>(
          loading: () => const [
            Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (_, _) => [
            RetryMessage(
              message: l10n.downloaderSearchFailed,
              actionLabel: l10n.retry,
              onAction: _retry,
            ),
          ],
          data: (results) => _results(context, state, results, enabled),
        ),
      ],
    );
  }

  List<Widget> _results(
    BuildContext context,
    DownloaderState state,
    DownloadSearchResults results,
    bool enabled,
  ) {
    final l10n = AppLocalizations.of(context);
    if (state.query.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.page,
            vertical: AppSpacing.sm,
          ),
          child: Text(
            l10n.downloaderIntro,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ];
    }
    if (results.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              Icon(context.icons.search, size: 32, color: AppColors.textMuted),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.downloaderNoResults,
                textAlign: TextAlign.center,
                style: AppTextStyles.title.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ];
    }
    return [
      if (results.albums.isNotEmpty) ...[
        DownloaderSectionTitle(title: l10n.downloaderAlbumsSection),
        for (final album in results.albums)
          DownloaderAlbumRow(
            album: album,
            onTap: () => _openAlbum(album, enabled: enabled),
          ),
      ],
      if (results.tracks.isNotEmpty) ...[
        DownloaderSectionTitle(title: l10n.downloaderTracksSection),
        for (final track in results.tracks)
          DownloaderTrackRow(
            track: track,
            enabled: enabled,
            onDownload: () => _downloadTrack(track),
          ),
      ],
    ];
  }
}

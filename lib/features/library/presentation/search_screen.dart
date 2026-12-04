import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/library_search.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_track_list.dart';
import 'package:alloy/features/library/presentation/search_notifier.dart';
import 'package:alloy/features/library/presentation/search_results_view.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Full-screen search over the library's tracks, albums and artists.
///
/// Playback is injected by the router so this feature never imports the
/// player feature's presentation layer.
class SearchScreen extends ConsumerStatefulWidget {
  /// Creates the search screen.
  const new({
    required this.onPlay,
    required this.onPlayNext,
    required this.onAddToQueue,
    this.currentTrackId,
    this.isPlaying = false,
    super.key,
  });

  /// Opens a track from the results.
  final PlayTracksCallback onPlay;

  /// Inserts a track right after the current one.
  final ValueChanged<Track> onPlayNext;

  /// Appends a track to the end of the queue.
  final ValueChanged<Track> onAddToQueue;

  /// Id of the track loaded in the player; its row marks itself.
  final String? currentTrackId;

  /// Whether the loaded track is playing.
  final bool isPlaying;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  var _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setQuery(String value) => setState(() => _query = value);

  void _rememberQuery() {
    ref.read(searchHistoryProvider.notifier).add(_controller.text);
  }

  /// Closes the keyboard and the text cursor before opening a result.
  void _unfocus() => FocusScope.of(context).unfocus();

  void _playTracks(List<Track> tracks, int index) {
    _rememberQuery();
    _unfocus();
    // Search is a way into the library: playing a result queues the whole
    // library at that track's place, so playback continues after the matches
    // instead of stopping at the end of the filtered list.
    final library = ref.read(libraryProvider).value ?? const <Track>[];
    final track = tracks[index];
    final libraryIndex = library.indexWhere((item) => item.id == track.id);
    if (libraryIndex < 0) {
      widget.onPlay(tracks, index);
      return;
    }
    widget.onPlay(library, libraryIndex);
  }

  void _openAlbum(Album album) {
    _rememberQuery();
    _unfocus();
    ref.read(libraryTabProvider.notifier).select(LibraryTab.albums);
    ref.read(libraryOpenDetailProvider.notifier).openAlbum(album);
    context.pop();
  }

  void _openArtist(Artist artist) {
    _rememberQuery();
    _unfocus();
    ref.read(libraryTabProvider.notifier).select(LibraryTab.artists);
    ref.read(libraryOpenDetailProvider.notifier).openArtist(artist);
    context.pop();
  }

  void _clearQuery() {
    _controller.clear();
    _setQuery('');
  }

  void _repeatQuery(String query) {
    _controller.text = query;
    _controller.selection = TextSelection.collapsed(offset: query.length);
    _setQuery(query);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final library = ref.watch(libraryProvider).value ?? const <Track>[];
    final hasQuery = _query.trim().isNotEmpty;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AlloyPageHeader(
            title: l10n.search,
            leading: IconButton(
              onPressed: () => context.pop(),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(context.icons.back, color: AppColors.textPrimary),
            ),
            center: TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _setQuery,
              onSubmitted: (_) => _rememberQuery(),
              style: AppTextStyles.title.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: l10n.searchHint,
                hintStyle: AppTextStyles.body.copyWith(
                  color: AppColors.textMuted,
                ),
                suffixIcon: hasQuery
                    ? IconButton(
                        onPressed: _clearQuery,
                        tooltip: l10n.close,
                        icon: Icon(
                          context.icons.close,
                          color: AppColors.textSecondary,
                        ),
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: hasQuery
                ? SearchResultsView(
                    results: searchLibrary(library, _query),
                    onPlay: _playTracks,
                    onPlayNext: widget.onPlayNext,
                    onAddToQueue: widget.onAddToQueue,
                    onOpenAlbum: _openAlbum,
                    onOpenArtist: _openArtist,
                    currentTrackId: widget.currentTrackId,
                    isPlaying: widget.isPlaying,
                  )
                : _HistoryView(
                    history: ref.watch(searchHistoryProvider),
                    onRepeat: _repeatQuery,
                  ),
          ),
        ],
      ),
    );
  }
}

/// Recent searches shown while the field is empty.
class _HistoryView extends ConsumerWidget {
  const new({required this.history, required this.onRepeat});

  final List<String> history;
  final ValueChanged<String> onRepeat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (history.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(searchHistoryProvider.notifier);

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        for (final query in history)
          _HistoryRow(
            query: query,
            onTap: () => onRepeat(query),
            onRemove: () => notifier.remove(query),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: notifier.clear,
              child: Text(
                l10n.clearHistory,
                style: AppTextStyles.action.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const new({required this.query, required this.onTap, required this.onRemove});

  final String query;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      splashFactory: NoSplash.splashFactory,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: SizedBox(
          height: AppSizing.trackRow,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  query,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: onRemove,
                tooltip: AppLocalizations.of(context).close,
                icon: Icon(
                  context.icons.close,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

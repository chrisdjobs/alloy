import 'dart:async';
import 'dart:math' as math;

import 'package:alloy/core/utils/duration_format.dart';
import 'package:alloy/features/discover/domain/discover_filters.dart';
import 'package:alloy/features/library/domain/library_repository.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/domain/playback_state.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:alloy/shared/widgets/marquee_text.dart';
import 'package:alloy/shared/widgets/no_tracks_state.dart';
import 'package:alloy/shared/widgets/retry_message.dart';
import 'package:alloy/shared/widgets/seek_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Plays [tracks] starting at [index].
typedef PlayTracksCallback = Future<void> Function(
  List<Track> tracks,
  int index,
);

/// Discover: a deck of the library's own tracks, one card at a time.
///
/// There is no remote catalog, so the deck deals local tracks picked by the
/// active filter. Every card previews only [discoverPreviewLength] seconds
/// taken from the middle of the track, so the intro and the outro never play;
/// "Dive in" leaves the preview and plays the whole track.
class DiscoverScreen extends StatefulWidget {
  /// Creates the discover screen.
  const new({
    required this.tracks,
    required this.playback,
    required this.repository,
    required this.onPlay,
    required this.onTogglePlayPause,
    required this.onNext,
    required this.onPrevious,
    required this.onSeek,
    required this.onPause,
    required this.favoriteTrackIds,
    required this.onToggleFavorite,
    required this.onDiveIn,
    required this.onOpenNowPlaying,
    required this.onChooseFolder,
    required this.onRetry,
    required this.playOnOpening,
    required this.backToMusicOnLeaving,
    required this.onPlayOnOpeningChanged,
    required this.onBackToMusicOnLeavingChanged,
    required this.onRestorePrevious,
    super.key,
  });

  /// Library tracks and their load state.
  final AsyncValue<List<Track>> tracks;

  /// Current playback, used to show the live position of the dealt track.
  final PlaybackState? playback;

  /// Source of the play and skip history behind the filters.
  final LibraryRepository repository;

  /// Loads the deck and plays it at a position.
  final PlayTracksCallback onPlay;

  /// Toggles play/pause of the loaded track.
  final Future<void> Function() onTogglePlayPause;

  /// Advances the player to the next track of the loaded deck.
  final VoidCallback onNext;

  /// Returns the player to the previous track of the loaded deck.
  final VoidCallback onPrevious;

  /// Seeks inside the loaded track.
  final Future<void> Function(Duration position) onSeek;

  /// Pauses the loaded track; unlike [onTogglePlayPause] it never resumes.
  final Future<void> Function() onPause;

  /// Ids of the tracks flagged as favorite, for the heart of the card.
  final Set<String> favoriteTrackIds;

  /// Flips the favorite flag of the track dealt by the card.
  final ValueChanged<String> onToggleFavorite;

  /// Leaves the preview and plays the loaded track from its start.
  final VoidCallback onDiveIn;

  /// Opens the now-playing panel over the deck.
  final VoidCallback onOpenNowPlaying;

  /// Opens the folder picker for the empty state.
  final VoidCallback onChooseFolder;

  /// Reloads the library after a failure.
  final VoidCallback onRetry;

  /// Whether the deck starts previewing as soon as the screen opens.
  final bool playOnOpening;

  /// Whether leaving the screen restores the queue that was playing before.
  final bool backToMusicOnLeaving;

  /// Changes [playOnOpening]; the router wires it to the settings notifier.
  final ValueChanged<bool> onPlayOnOpeningChanged;

  /// Changes [backToMusicOnLeaving]; the router wires it to the settings.
  final ValueChanged<bool> onBackToMusicOnLeavingChanged;

  /// Restores the queue that was playing before Discover took over.
  final Future<void> Function(PlaybackState? previous) onRestorePrevious;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  DiscoverFilter _filter = DiscoverFilter.newTracks;
  List<Track> _deck = const [];
  List<Track>? _source;
  Set<String> _matchingIds = const {};
  var _index = 0;
  var _loading = false;

  /// Last filter request; older asynchronous results are dropped.
  var _filterRequest = 0;

  /// Track whose preview seek was already requested.
  String? _previewAppliedFor;

  /// Track playing in full instead of its preview.
  String? _divingInId;

  /// Whether the deck plays whole tracks, not their 30 second preview.
  ///
  /// Dive in turns it on and Pass or Back turns it off: the listener asked
  /// for whole tracks, so skipping there must not jump to the middle.
  var _fullTrackMode = false;

  /// Guards the automatic advance so a burst of position events advances once.
  var _advancing = false;

  /// Whether a preview sync is already waiting for the end of the frame.
  var _syncScheduled = false;

  /// Playback the mini-player held before Discover took over the queue.
  PlaybackState? _previousPlayback;

  /// Whether Discover has loaded its deck into the shared player.
  var _tookOver = false;

  /// Whether the screen is the active branch (its tickers are enabled).
  var _active = false;

  /// Guards a late leave from acting after the screen was entered again.
  var _activation = 0;

  /// Pending reaction to a ticker change; only the last one runs.
  var _tickerRequest = 0;

  /// Whether opening the screen still has to start the deck on its own.
  var _autoPlayPending = false;

  Track? get _current => _deck.isEmpty ? null : _deck[_index];

  @override
  void initState() {
    super.initState();
    _source = widget.tracks.value;
    unawaited(_applyFilter());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Every branch stays mounted; the shell enables tickers only for the
    // active one, so this is what tells Discover it was entered or left.
    final active = TickerMode.valuesOf(context).enabled;
    if (active == _active) return;
    _active = active;
    // Entering and leaving write to the shared player, and its state streams
    // emit synchronously: Riverpod rejects that write while the tree is being
    // built. React at the end of the frame instead.
    final request = ++_tickerRequest;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || request != _tickerRequest) return;
      if (active) {
        _enter();
      } else {
        unawaited(_leave());
      }
    });
  }

  /// Captures the queue to come back to and auto-plays when configured.
  void _enter() {
    _activation++;
    _autoPlayPending = widget.playOnOpening;
    // The player still holds the mini-player queue unless Discover left its
    // own deck loaded (leaving with the restore switch off).
    if (!_tookOver) _previousPlayback = widget.playback;
    _tryAutoPlay();
  }

  /// Pauses Discover on leaving and brings the previous queue back.
  Future<void> _leave() async {
    _autoPlayPending = false;
    if (!_tookOver) return;
    final activation = ++_activation;
    final previous = _previousPlayback;
    final restore =
        widget.backToMusicOnLeaving &&
        previous != null &&
        previous.originalQueue.isNotEmpty;
    // Pause first so the deck never sounds while the queue is replaced.
    await widget.onPause();
    if (activation != _activation) return;
    if (!restore) return;
    await widget.onRestorePrevious(previous);
    if (activation != _activation) return;
    _tookOver = false;
  }

  /// Starts the deck on its own once it is dealt and the switch allows it.
  void _tryAutoPlay() {
    if (!_autoPlayPending || !_active || _deck.isEmpty) return;
    _autoPlayPending = false;
    _startDeck();
  }

  @override
  void didUpdateWidget(covariant DiscoverScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final tracks = widget.tracks.value;
    if (!identical(tracks, _source)) {
      _source = tracks;
      // Play counts and skips also update the library stream, and re-dealing
      // then would swap the card under the listener. Only a deck without
      // cards, such as the one of a fresh install, is dealt again.
      if (_deck.isEmpty) {
        _loading = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_applyFilter());
        });
      }
    }
    _schedulePreviewSync();
  }

  /// Runs [_syncPreview] once the frame is over.
  ///
  /// The playback state arrives on every position tick, so syncing straight
  /// from `didUpdateWidget` would call the player while the tree is being
  /// built. Seeking then emits another state, which rebuilds the tree again
  /// and locks the screen.
  void _schedulePreviewSync() {
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (mounted) _syncPreview();
    });
  }

  /// Reads the ids that match [_filter] and deals a new deck.
  Future<void> _applyFilter() async {
    final request = ++_filterRequest;
    final source = _source;
    _loading = true;
    // The library has not emitted yet, so the deck keeps its spinner.
    if (source == null) return;

    final now = DateTime.now();
    final Set<String> ids;
    switch (_filter) {
      case DiscoverFilter.newTracks:
        ids = newTrackIds(source, now: now);
      case DiscoverFilter.forgotten:
        final played = await widget.repository.playedTrackIds(
          now.subtract(discoverForgottenWindow),
        );
        ids = forgottenTrackIds(source, played);
      case DiscoverFilter.secondGo:
        final window = secondGoWindow(now: now);
        ids = await widget.repository.abandonedTrackIds(window.from, window.to);
    }

    if (!mounted || request != _filterRequest) return;
    setState(() {
      _matchingIds = ids;
      _loading = false;
      _deal();
    });
    _tryAutoPlay();
  }

  /// Rebuilds the deck from the tracks that match the active filter.
  void _deal() {
    _index = 0;
    _previewAppliedFor = null;
    _divingInId = null;
    _advancing = false;
    _fullTrackMode = false;
    final source = _source;
    if (source == null) {
      _deck = const [];
      return;
    }
    _deck = [
      for (final track in source)
        if (_matchingIds.contains(track.id)) track,
    ]..shuffle();
  }

  void _selectFilter(DiscoverFilter filter) {
    if (_filter == filter) return;
    setState(() {
      _filter = filter;
      _loading = true;
      _deck = const [];
      _matchingIds = const {};
      _index = 0;
      _previewAppliedFor = null;
      _divingInId = null;
      _advancing = false;
    });
    unawaited(_applyFilter());
  }

  /// Whether the player queue is this deck, at the same position.
  ///
  /// The screen owns the queue only after loading the deck itself; when the
  /// listener plays something else, the card must not seek inside it. The deck
  /// is the player's loaded order, so the comparison uses
  /// [PlaybackState.originalIndex].
  bool _ownsQueue(PlaybackState? playback) {
    final index = playback?.originalIndex;
    return playback != null &&
        index != null &&
        index >= 0 &&
        index < _deck.length &&
        playback.queueLength == _deck.length &&
        playback.track?.id == _deck[index].id;
  }

  /// Applies the preview seek and advances when the preview is over.
  void _syncPreview() {
    final playback = widget.playback;
    final current = _current;
    if (playback == null || current == null) return;

    final owned = _ownsQueue(playback);
    if (owned && playback.originalIndex != _index) {
      setState(() {
        _index = playback.originalIndex!;
        _previewAppliedFor = null;
        _divingInId = null;
        _advancing = false;
      });
    }

    final track = _current;
    if (!owned || track == null || playback.track?.id != track.id) return;
    if (_fullTrackMode) return;
    if (!playback.playing || _divingInId == track.id) return;
    // A seek issued while the source is still loading is dropped when the load
    // completes and the position resets to zero. Waiting for the player to be
    // ready is what makes the preview seek land, so the seekbar moves.
    if (playback.processingState != PlaybackProcessingState.ready) return;

    final known = playback.duration ?? track.duration;
    final start = discoverPreviewStart(known);
    if (_previewAppliedFor != track.id) {
      // Without a length the preview would start at zero; wait for the player
      // to report it so the middle of the track is what plays.
      if (known == null) return;
      _previewAppliedFor = track.id;
      if (start > Duration.zero) unawaited(widget.onSeek(start));
      return;
    }
    if (_advancing) return;
    final length = discoverPreviewEnd(known);
    if (playback.position - start < length) return;
    _advancing = true;
    _advance(forward: true);
  }

  void _toggle() {
    final current = _current;
    if (current == null) return;
    if (widget.playback?.track?.id == current.id) {
      unawaited(widget.onTogglePlayPause());
    } else {
      _startDeck();
    }
  }

  void _startDeck() {
    _tookOver = true;
    _autoPlayPending = false;
    setState(() {
      _previewAppliedFor = null;
      _divingInId = null;
      _advancing = false;
      // Starting the deck from its card means previews again, even when the
      // card was left playing in full before the queue was replaced elsewhere.
      _fullTrackMode = false;
    });
    unawaited(widget.onPlay(_deck, _index));
  }

  void _pass() => _advance(forward: true);

  void _back() => _advance(forward: false);

  void _advance({required bool forward}) {
    if (_deck.isEmpty) return;
    // Leaving a whole track for the next card is not skipping a preview, and
    // the card after this one goes back to its 30 second preview.
    final wasFullTrack = _fullTrackMode;
    _fullTrackMode = false;
    if (!wasFullTrack) _recordSkipIfAbandoned();
    final owned = _ownsQueue(widget.playback);
    final atEdge = forward ? _index >= _deck.length - 1 : _index <= 0;

    if (owned && !atEdge) {
      if (forward) {
        widget.onNext();
      } else {
        widget.onPrevious();
      }
      return;
    }

    final next = forward
        ? (_index + 1) % _deck.length
        : (_index - 1 + _deck.length) % _deck.length;
    if (owned) {
      // The queue cannot wrap on its own, so reload it from the other side.
      unawaited(widget.onPlay(_deck, next));
      return;
    }
    setState(() {
      _index = next;
      _previewAppliedFor = null;
      _divingInId = null;
      _advancing = false;
    });
  }

  /// Records a skip when the card is left before its preview completes.
  ///
  /// A preview listened to the end already counts as a play in the player, so
  /// only an early exit is a skip. Diving in means the listener chose the
  /// whole track, which is not a skip either.
  void _recordSkipIfAbandoned() {
    final current = _current;
    final playback = widget.playback;
    if (current == null || playback == null) return;
    if (!_ownsQueue(playback)) return;
    if (playback.track?.id != current.id) return;
    if (_divingInId == current.id) return;
    final start = discoverPreviewStart(playback.duration ?? current.duration);
    final length = discoverPreviewEnd(playback.duration ?? current.duration);
    if (playback.position - start >= length) return;
    unawaited(widget.repository.recordSkip(current.id));
  }

  void _diveIn() {
    final current = _current;
    if (current == null) return;
    setState(() {
      _divingInId = current.id;
      _fullTrackMode = true;
    });
    _tookOver = true;
    if (widget.playback?.track?.id == current.id) {
      widget.onDiveIn();
    } else {
      unawaited(widget.onPlay(_deck, _index));
    }
    widget.onOpenNowPlaying();
  }

  void _openOptions(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
      ),
      builder: (context) => _DiscoverOptionsSheet(
        playOnOpening: widget.playOnOpening,
        backToMusicOnLeaving: widget.backToMusicOnLeaving,
        onPlayOnOpeningChanged: widget.onPlayOnOpeningChanged,
        onBackToMusicOnLeavingChanged: widget.onBackToMusicOnLeavingChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = _current;
    final tracks = widget.tracks;
    final library = tracks.value;
    final showFilters = library != null && library.isNotEmpty;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AlloyPageHeader(
            title: l10n.discoverTitle,
            actions: [
              if (current != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Text(
                    l10n.queuePosition(_index + 1, _deck.length),
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              IconButton(
                onPressed: () => _openOptions(context),
                tooltip: l10n.moreOptions,
                icon: Icon(context.icons.more),
              ),
            ],
          ),
          if (showFilters)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _FilterChips(selected: _filter, onSelected: _selectFilter),
            ),
          Expanded(
            child: switch (tracks) {
              AsyncValue(hasError: true) => RetryMessage(
                message: l10n.error,
                actionLabel: l10n.retry,
                onAction: widget.onRetry,
              ),
              AsyncValue(:final value?) when value.isEmpty => NoTracksState(
                onChooseFolder: widget.onChooseFolder,
              ),
              _ when _loading && _deck.isEmpty => const Center(
                child: CircularProgressIndicator(),
              ),
              _ when current == null => const _EmptyFilter(),
              _ => _buildDeck(l10n, current),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDeck(AppLocalizations l10n, Track track) {
    final playback = widget.playback;
    final loaded = playback?.track?.id == track.id;
    final divingIn = _fullTrackMode || _divingInId == track.id;
    final duration = playback?.duration ?? track.duration;
    final start = discoverPreviewStart(duration);
    final previewEnd = discoverPreviewEnd(duration);

    final Duration position;
    final Duration total;
    if (divingIn) {
      position = loaded ? playback!.position : Duration.zero;
      total = duration ?? Duration.zero;
    } else {
      position = loaded
          ? _clampDuration(
              playback!.position - start,
              Duration.zero,
              previewEnd,
            )
          : Duration.zero;
      total = previewEnd;
    }

    return _Deck(
      track: track,
      position: position,
      total: total,
      seekable: loaded && total > Duration.zero,
      playing: loaded && (playback?.playing ?? false),
      onSeek: (value) =>
          unawaited(widget.onSeek(divingIn ? value : start + value)),
      onPlayPause: _toggle,
      onBack: _back,
      onPass: _pass,
      favorite: widget.favoriteTrackIds.contains(track.id),
      onToggleFavorite: () => widget.onToggleFavorite(track.id),
      onDiveIn: _diveIn,
    );
  }
}

Duration _clampDuration(Duration value, Duration min, Duration max) {
  if (value < min) return min;
  if (value > max) return max;
  return value;
}

/// Row of chips that picks the tracks dealt by the deck.
class _FilterChips extends StatelessWidget {
  const new({required this.selected, required this.onSelected});

  final DiscoverFilter selected;
  final ValueChanged<DiscoverFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        children: [
          for (final (index, filter) in DiscoverFilter.values.indexed) ...[
            if (index > 0) const SizedBox(width: AppSpacing.sm),
            AppChoiceChip(
              label: _filterLabel(l10n, filter),
              selected: selected == filter,
              onTap: () => onSelected(filter),
            ),
          ],
        ],
      ),
    );
  }
}

String _filterLabel(AppLocalizations l10n, DiscoverFilter filter) {
  return switch (filter) {
    DiscoverFilter.newTracks => l10n.discoverNew,
    DiscoverFilter.forgotten => l10n.discoverForgotten,
    DiscoverFilter.secondGo => l10n.discoverSecondGo,
  };
}

class _Deck extends StatelessWidget {
  const new({
    required this.track,
    required this.position,
    required this.total,
    required this.seekable,
    required this.playing,
    required this.onSeek,
    required this.onPlayPause,
    required this.onBack,
    required this.onPass,
    required this.favorite,
    required this.onToggleFavorite,
    required this.onDiveIn,
  });

  final Track track;
  final Duration position;
  final Duration total;
  final bool seekable;
  final bool playing;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onPlayPause;
  final VoidCallback onBack;
  final VoidCallback onPass;
  final bool favorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onDiveIn;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The cover takes the room the other rows leave, so the card fits
          // any screen without scrolling and the actions stay in reach.
          Expanded(
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) => ArtworkImage(
                  artworkRef: track.artworkRef,
                  size: math.min(
                    constraints.maxWidth,
                    math.min(constraints.maxHeight, AppSizing.discoverCardMax),
                  ),
                  borderRadius: AppRadii.artworkLarge,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: MarqueeText(
              text: track.title,
              isPlaying: playing,
              style: AppTextStyles.playerTitle.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (track.artist != null)
            Text(
              track.artist!,
              maxLines: 1,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          SeekBar(
            position: position,
            duration: seekable ? total : null,
            seed: track.id.hashCode,
            onSeek: onSeek,
          ),
          Row(
            children: [
              Text(formatTrackDuration(position), style: _timeStyle),
              const Spacer(),
              Text(formatTrackDuration(total), style: _timeStyle),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _DeckAction(
                  label: l10n.discoverBack,
                  icon: context.icons.back,
                  onTap: onBack,
                ),
              ),
              Expanded(
                child: _DeckAction(
                  label: l10n.discoverPass,
                  icon: context.icons.pass,
                  onTap: onPass,
                ),
              ),
              Expanded(
                child: _DeckAction(
                  label: playing ? l10n.pause : l10n.play,
                  icon: playing ? context.icons.pause : context.icons.play,
                  emphasized: true,
                  onTap: onPlayPause,
                ),
              ),
              Expanded(
                child: _DeckAction(
                  label: l10n.discoverSave,
                  semanticsLabel: favorite ? l10n.unfavorite : l10n.favorite,
                  icon: favorite
                      ? context.icons.favoriteFilled
                      : context.icons.favorite,
                  active: favorite,
                  onTap: onToggleFavorite,
                ),
              ),
              Expanded(
                child: _DeckAction(
                  label: l10n.discoverDiveIn,
                  icon: context.icons.forward,
                  onTap: onDiveIn,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Empty deck of the active filter, with the chips still in reach.
class _EmptyFilter extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Text(
          l10n.discoverEmptyFilter,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

class _DeckAction extends StatelessWidget {
  const new({
    required this.label,
    required this.icon,
    required this.onTap,
    this.semanticsLabel,
    this.emphasized = false,
    this.active = false,
  });

  final String label;
  final String? semanticsLabel;
  final IconData icon;
  final VoidCallback onTap;
  final bool emphasized;

  /// Paints the glyph with the accent color, for toggles that are on.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final size = emphasized
        ? AppSizing.discoverPlayButton
        : AppSizing.discoverActionButton;
    final foreground = emphasized
        ? AppColors.onAccent
        : (active ? accent : AppColors.textSecondary);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: semanticsLabel ?? label,
          child: Material(
            color: emphasized ? accent : AppColors.surface,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox.square(
                dimension: size,
                child: Center(
                  child: Icon(
                    icon,
                    size: emphasized ? 30 : 22,
                    color: foreground,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          label,
          maxLines: 1,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.label.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

final TextStyle _timeStyle = AppTextStyles.playerMeta.copyWith(
  color: AppColors.textSecondary,
);

/// Discover options: the switches that control its playback.
class _DiscoverOptionsSheet extends StatefulWidget {
  const new({
    required this.playOnOpening,
    required this.backToMusicOnLeaving,
    required this.onPlayOnOpeningChanged,
    required this.onBackToMusicOnLeavingChanged,
  });

  final bool playOnOpening;
  final bool backToMusicOnLeaving;
  final ValueChanged<bool> onPlayOnOpeningChanged;
  final ValueChanged<bool> onBackToMusicOnLeavingChanged;

  @override
  State<_DiscoverOptionsSheet> createState() => _DiscoverOptionsSheetState();
}

class _DiscoverOptionsSheetState extends State<_DiscoverOptionsSheet> {
  late bool _playOnOpening = widget.playOnOpening;
  late bool _backToMusicOnLeaving = widget.backToMusicOnLeaving;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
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
            Text(l10n.discoverTitle, style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.xl),
            SwitchListTile(
              value: _playOnOpening,
              onChanged: (enabled) {
                setState(() => _playOnOpening = enabled);
                widget.onPlayOnOpeningChanged(enabled);
              },
              title: Text(
                l10n.discoverPlayOnOpening,
                style: AppTextStyles.trackTitle,
              ),
              subtitle: Text(
                l10n.discoverPlayOnOpeningSubtitle,
                style: AppTextStyles.trackArtist.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.onAccent,
              activeTrackColor: accent,
              inactiveThumbColor: AppColors.textMuted,
              inactiveTrackColor: AppColors.outline,
            ),
            SwitchListTile(
              value: _backToMusicOnLeaving,
              onChanged: (enabled) {
                setState(() => _backToMusicOnLeaving = enabled);
                widget.onBackToMusicOnLeavingChanged(enabled);
              },
              title: Text(
                l10n.discoverBackToMusicOnLeaving,
                style: AppTextStyles.trackTitle,
              ),
              subtitle: Text(
                l10n.discoverBackToMusicOnLeavingSubtitle,
                style: AppTextStyles.trackArtist.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.onAccent,
              activeTrackColor: accent,
              inactiveThumbColor: AppColors.textMuted,
              inactiveTrackColor: AppColors.outline,
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:async';
import 'dart:math' as math;

import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/artwork_file_exporter.dart';
import 'package:alloy/features/library/domain/opened_track.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/data/queue_shuffle_order.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// Favorite wiring of the media notification's custom control.
final class FavoriteControls {
  /// Creates the wiring around the library favorites.
  const new({
    required this.favoriteTrackIds,
    required this.toggleFavorite,
    required this.label,
  });

  /// Emits the ids of the tracks flagged as favorite.
  final Stream<Set<String>> favoriteTrackIds;

  /// Flips the favorite flag of the given track id.
  final Future<void> Function(String trackId) toggleFavorite;

  /// Label of the control for the favorite state of the current track.
  final String Function(bool favorite) label;
}

/// Loads the saved session back into a handler rebuilt after process death.
///
/// The system can kill the app process while the notification stays alive, so
/// the media buttons reach a fresh handler with an empty queue. Returns the
/// tracks to load, the index to start at and the position to resume from, or
/// null when there is nothing to restore.
typedef RestoreQueue =
    Future<({List<Track> tracks, int initialIndex, Duration position})?>
    Function();

/// Connects just_audio to the system media session.
///
/// Android renders it as the media notification, Linux exposes it over MPRIS.
final class AlloyAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  /// Creates a handler whose player opens tracks through [resolveUri].
  ///
  /// [audioPipeline] carries the platform audio effects, such as the equalizer;
  /// platforms without effects leave it null. [favoriteControls] replaces the
  /// stop button of the notification with a favorite toggle; platforms without
  /// a notification keep the stop button. [restoreQueue] loads the saved
  /// session when a media button reaches a handler whose queue is still empty.
  new({
    required this.resolveUri,
    required this.artworkRepository,
    required this.artworkExporter,
    AudioPipeline? audioPipeline,
    FavoriteControls? favoriteControls,
    this.restoreQueue,
  }) : player = AudioPlayer(audioPipeline: audioPipeline),
       _favoriteControls = favoriteControls {
    player
      ..playerStateStream.listen(_broadcastState)
      ..currentIndexStream.listen(_broadcastCurrentItem)
      ..positionStream.listen(_positionChanged);
    _favoritesWatch = favoriteControls?.favoriteTrackIds.listen(
      _favoritesChanged,
      onError: (Object error, StackTrace stackTrace) {
        Logger.error(
          'Could not watch the favorites of the notification',
          error: error,
          stackTrace: stackTrace,
        );
      },
    );
  }

  /// Action the notification sends when the favorite button is pressed.
  static const favoriteAction = 'toggleFavorite';

  /// Smallest position jump treated as a seek or a track change.
  ///
  /// The stream ticks about five times per second during normal playback, so
  /// only a real discontinuity reaches the session.
  static const _positionJump = Duration(milliseconds: 750);

  /// Position the last session broadcast described.
  ///
  /// The system projects the position forward on its own while playing, so the
  /// session only needs an update when that projection stops being true.
  Duration _lastPosition = Duration.zero;

  /// Upcoming tracks whose covers are resolved after the current one.
  ///
  /// The system session only shows the current item, so covers are resolved
  /// as tracks approach the head of the queue instead of exporting the whole
  /// queue. A short look-ahead keeps the next skips and the queue sheet warm.
  static const int _artworkLookAhead = 4;

  /// Turns a track into the URI the player should open.
  final TrackUriResolver resolveUri;

  /// Resolves the cover the media notification shows.
  final ArtworkRepository artworkRepository;

  /// Writes covers to a file the system media session can read.
  final ArtworkFileExporter artworkExporter;

  /// Player that does the actual decoding.
  final AudioPlayer player;

  /// Loads the saved queue when a media button reaches an empty handler.
  ///
  /// Android may kill the app process while the notification stays alive. The
  /// notification then reaches a fresh handler whose queue is empty, so play
  /// and skip have nothing to act on until the saved session is restored.
  final RestoreQueue? restoreQueue;

  /// Whether a media button triggered a session restore that is still running.
  ///
  /// Guards against a second tap restoring the same session twice while the
  /// first restore is reading the database.
  var _restoring = false;

  /// Sequence of playlist loads; a newer one supersedes the one in flight.
  ///
  /// Exporting the covers is asynchronous, so a stale queue could otherwise
  /// replace the session queue after the newer one was already published.
  var _playlistRequest = 0;

  /// Cover of each track in the session, by track id.
  ///
  /// Keyed by id so a queue reorder never pairs a track with another cover.
  final _artworkRefs = <String, ArtworkRef?>{};

  /// Track ids whose cover is being resolved, to skip duplicate work.
  final _warming = <String>{};

  /// Order the player follows while shuffle is on.
  ///
  /// Kept by the handler so an insertion can decide its playing position
  /// instead of letting just_audio pick a random one.
  final _shuffleOrder = QueueShuffleOrder();

  /// Favorite wiring of the notification, when the platform has one.
  final FavoriteControls? _favoriteControls;

  /// Ids of the tracks flagged as favorite, kept up to date by the library.
  final _favoriteIds = <String>{};

  /// Watches the favorites while the handler lives.
  StreamSubscription<Set<String>>? _favoritesWatch;

  /// Replaces the queue and starts the track at [initialIndex].
  ///
  /// Covers never delay the first sound: the current one and the look-ahead
  /// window resolve in the background after the audio sources are set, and
  /// the notification picks up its art when they land. Resolving artwork
  /// before playback made every track tap wait for an extraction; resolving
  /// the whole queue made a large library slower and slower.
  Future<void> setPlaylist(List<Track> tracks, {int initialIndex = 0}) async {
    final request = ++_playlistRequest;
    _artworkRefs
      ..clear()
      ..addEntries([
        for (final track in tracks) MapEntry(track.id, track.artworkRef),
      ]);
    queue.add([
      for (final track in tracks)
        MediaItem(
          id: track.id,
          title: track.title,
          artist: track.artist,
          album: track.album,
          duration: track.duration,
        ),
    ]);
    await player.setAudioSources(
      [
        for (final track in tracks)
          AudioSource.uri(resolveUri(track), tag: track.id),
      ],
      initialIndex: initialIndex,
      shuffleOrder: _shuffleOrder,
    );
    if (request != _playlistRequest) return;
    mediaItem.add(queue.value[initialIndex]);
    // The rest of the queue resolves in the background, so it never delays
    // the first sound of the track that was just tapped.
    unawaited(_warmArtwork(initialIndex, request));
  }

  /// Inserts [track] at [sequenceIndex] and [effectiveIndex] of the queue.
  ///
  /// [effectiveIndex] is the row the queue sheet paints; with shuffle on it
  /// differs from [sequenceIndex], which is the position in the loaded order.
  /// The source is added in place, so playback keeps its position and never
  /// stops for a reload.
  Future<void> insertTrack(
    Track track, {
    required int sequenceIndex,
    required int effectiveIndex,
  }) async {
    final previous = queue.value;
    final items = List<MediaItem>.of(previous)
      ..insert(
        sequenceIndex,
        MediaItem(
          id: track.id,
          title: track.title,
          artist: track.artist,
          album: track.album,
          duration: track.duration,
        ),
      );
    _artworkRefs[track.id] = track.artworkRef;
    _shuffleOrder.insertAt = effectiveIndex;
    try {
      // The sequence is updated before the first await of this method, so the
      // engine queue and the player sequence change together and no snapshot
      // can show one of them ahead of the other.
      await player.insertAudioSource(
        sequenceIndex,
        AudioSource.uri(resolveUri(track), tag: track.id),
      );
    } on Object {
      _shuffleOrder.insertAt = null;
      // The platform call can fail after the source joined the sequence;
      // drop it so the player keeps matching the session queue again.
      try {
        await player.removeAudioSourceAt(sequenceIndex);
      } on Object {
        // The player is already unusable; the original error is the useful one.
      }
      rethrow;
    }
    await updateQueue(items);
    // A track added near the head of the queue gets its cover ready before it
    // starts, like the tracks a playlist load warms.
    unawaited(_warmArtwork(sequenceIndex, _playlistRequest));
  }

  /// Moves the queue item at [oldIndex] to [newIndex] without reloading.
  ///
  /// Reorders the player sequence and the media session queue together, so the
  /// notification order and the playback order never diverge.
  Future<void> moveQueueItem(int oldIndex, int newIndex) async {
    final items = List<MediaItem>.of(queue.value);
    if (oldIndex < 0 || oldIndex >= items.length) return;
    if (newIndex < 0 || newIndex >= items.length) return;
    if (oldIndex == newIndex) return;
    // The player sequence changes before the first await, so the engine queue
    // and the player never disagree in a snapshot; the session queue follows.
    await player.moveAudioSource(oldIndex, newIndex);
    items.insert(newIndex, items.removeAt(oldIndex));
    await updateQueue(items);
  }

  /// Moves the source at [sequenceIndex] to [row] of the playing order.
  ///
  /// The loaded sequence is untouched: only the shuffle permutation changes,
  /// so nothing reloads and the current track keeps sounding. Moving an index
  /// onto itself leaves the sequence alone while the re-inserted order still
  /// places the source at [row].
  Future<void> moveQueueRow(int sequenceIndex, int row) async {
    _shuffleOrder.insertAt = row;
    try {
      await player.moveAudioSource(sequenceIndex, sequenceIndex);
    } on Object {
      _shuffleOrder.insertAt = null;
      rethrow;
    }
  }

  /// Releases the platform player.
  Future<void> dispose() async {
    await _favoritesWatch?.cancel();
    await player.dispose();
  }

  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async {
    final controls = _favoriteControls;
    if (name != favoriteAction || controls == null) {
      return await super.customAction(name, extras);
    }
    final trackId = _currentTrackId;
    if (trackId != null && !isOpenedTrackId(trackId)) {
      await controls.toggleFavorite(trackId);
    }
    return true;
  }

  /// Loads the saved session before a media command runs on an empty queue.
  ///
  /// A handler rebuilt after the process died has no source loaded, so the
  /// notification's play or skip would be a no-op. The saved queue is loaded
  /// first and the position is resumed before the command reaches the player.
  Future<void> _restoreIfNeeded() async {
    if (_restoring || queue.value.isNotEmpty) return;
    final restore = restoreQueue;
    if (restore == null) return;
    _restoring = true;
    try {
      final session = await restore();
      // A startup restore may have populated the queue while this command
      // waited for its turn; loading it again would interrupt the player.
      if (session == null || queue.value.isNotEmpty) return;
      await setPlaylist(session.tracks, initialIndex: session.initialIndex);
      if (session.position > Duration.zero) {
        await player.seek(session.position);
      }
    } on Object catch (error, stackTrace) {
      Logger.error(
        'Could not restore the playback session from the notification',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _restoring = false;
    }
  }

  @override
  Future<void> play() async {
    await _restoreIfNeeded();
    await player.play();
  }

  @override
  Future<void> pause() => player.pause();

  /// Pauses instead of stopping when the notification is swiped away.
  ///
  /// The default handler stops the service, which also tears down the cached
  /// Flutter engine, so the widget and a later play would find no session.
  /// Keeping the service alive preserves the queue for the widget and for
  /// playback resumed from the media session.
  @override
  Future<void> onNotificationDeleted() => pause();

  @override
  Future<void> stop() async {
    await player.stop();
    await super.stop();
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    await player.setShuffleModeEnabled(
      shuffleMode != AudioServiceShuffleMode.none,
    );
    // The player emits no state event for a mode change; refresh the session.
    _broadcastState(player.playerState);
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    await player.setLoopMode(switch (repeatMode) {
      AudioServiceRepeatMode.none => LoopMode.off,
      AudioServiceRepeatMode.one => LoopMode.one,
      AudioServiceRepeatMode.all => LoopMode.all,
      // just_audio has no group repeat; repeat the whole queue instead.
      AudioServiceRepeatMode.group => LoopMode.all,
    });
    _broadcastState(player.playerState);
  }

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> skipToNext() async {
    await _restoreIfNeeded();
    await player.seekToNext();
  }

  @override
  Future<void> skipToPrevious() async {
    await _restoreIfNeeded();
    await player.seekToPrevious();
  }

  @override
  Future<void> skipToQueueItem(int index) =>
      player.seek(Duration.zero, index: index);

  /// Resolves the covers around [fromIndex] away from the playback path.
  ///
  /// The next track is resolved first: its cover has to be cached when it
  /// becomes current, or the player paints a placeholder while it extracts.
  /// The current track follows (its art may still be missing after a fresh
  /// load) and then the rest of a short window. Only a short window is
  /// covered: the session shows the current item, and exporting every cover
  /// of a 10k-track queue would be the very work this path avoids. The queue
  /// is broadcast once per window, since each broadcast serializes the whole
  /// queue to the platform.
  Future<void> _warmArtwork(int fromIndex, int request) async {
    final items = queue.value;
    if (items.isEmpty) return;
    final end = math.min(fromIndex + _artworkLookAhead + 1, items.length);
    final order = <int>[
      if (fromIndex + 1 < end) fromIndex + 1,
      if (fromIndex < end) fromIndex,
      for (var i = fromIndex + 2; i < end; i++) i,
    ];
    final resolved = <String, Uri>{};
    for (final i in order) {
      if (request != _playlistRequest) return;
      final item = items[i];
      if (item.artUri != null || !_warming.add(item.id)) continue;
      try {
        final uri = await _artworkUri(_artworkRefs[item.id]);
        if (uri != null) resolved[item.id] = uri;
      } finally {
        _warming.remove(item.id);
      }
    }
    if (request != _playlistRequest || resolved.isEmpty) return;
    final updated = [
      for (final item in queue.value)
        if (resolved[item.id] case final uri?)
          item.copyWith(artUri: uri)
        else
          item,
    ];
    queue.add(updated);
    final index = player.currentIndex;
    if (index != null && index >= 0 && index < updated.length) {
      mediaItem.add(updated[index]);
    }
  }

  /// Exports [ref]'s cover to a file the media session can read.
  ///
  /// Returns null when the track has no cover or the export fails; the
  /// notification then shows the metadata without artwork.
  Future<Uri?> _artworkUri(ArtworkRef? ref) async {
    if (ref == null) return null;
    try {
      final visual = await artworkRepository.visualFor(ref, ArtworkSize.small);
      if (visual == null) return null;
      return await artworkExporter.export(ref.hash, visual.cover);
    } on Object catch (error, stackTrace) {
      Logger.error(
        'Could not export the notification artwork',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  void _broadcastState(PlayerState state, {Duration? position}) {
    // Opened files have no library row to store a favorite in, so they keep
    // the stop button instead of the heart.
    final showsFavorite =
        _favoriteControls != null && !isOpenedTrackId(_currentTrackId ?? '');
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          if (state.playing) MediaControl.pause else MediaControl.play,
          if (showsFavorite) _favoriteControl() else MediaControl.stop,
          MediaControl.skipToNext,
        ],
        systemActions: const {MediaAction.seek},
        // The favorite control is a session custom action, not a notification
        // action, so the notification only has three buttons when it is
        // present. Android < 13 builds the compact view from these indices and
        // kills the app when one points past the notification's actions.
        androidCompactActionIndices: showsFavorite
            ? const [0, 1, 2]
            : const [0, 1, 3],
        processingState: _audioProcessingState(state.processingState),
        playing: state.playing,
        updatePosition: position ?? player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
        queueIndex: player.currentIndex,
        repeatMode: switch (player.loopMode) {
          LoopMode.off => AudioServiceRepeatMode.none,
          LoopMode.one => AudioServiceRepeatMode.one,
          LoopMode.all => AudioServiceRepeatMode.all,
        },
        shuffleMode: player.shuffleModeEnabled
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
      ),
    );
  }

  /// Notification control that toggles the favorite flag of the current track.
  MediaControl _favoriteControl() {
    final trackId = _currentTrackId;
    final favorite = trackId != null && _favoriteIds.contains(trackId);
    return MediaControl.custom(
      androidIcon: favorite
          ? 'drawable/audio_service_favorite_filled'
          : 'drawable/audio_service_favorite',
      label: _favoriteControls!.label(favorite),
      name: favoriteAction,
    );
  }

  /// Id of the track the player is on, if any.
  String? get _currentTrackId {
    final index = player.currentIndex;
    final items = queue.value;
    if (index == null || index < 0 || index >= items.length) return null;
    return items[index].id;
  }

  /// Republishes the controls when the current track flips its favorite flag.
  void _favoritesChanged(Set<String> ids) {
    final trackId = _currentTrackId;
    final wasFavorite = trackId != null && _favoriteIds.contains(trackId);
    _favoriteIds
      ..clear()
      ..addAll(ids);
    final favorite = trackId != null && _favoriteIds.contains(trackId);
    if (favorite != wasFavorite) _broadcastState(player.playerState);
  }

  void _positionChanged(Duration position) {
    final jump = (position - _lastPosition).abs();
    _lastPosition = position;
    if (jump < _positionJump) return;
    // An auto-advance or a seek breaks the projection the session keeps from
    // the last update. Without a fresh state the notification would show the
    // previous track's position on the new one, clamped to its duration.
    _broadcastState(player.playerState, position: position);
  }

  void _broadcastCurrentItem(int? index) {
    final items = queue.value;
    if (index == null || index < 0 || index >= items.length) return;
    final item = items[index];
    mediaItem.add(item);
    // Skipping while paused emits no player state event, so the controls have
    // to follow the new track here for the favorite button to stay honest.
    if (_favoriteControls != null) _broadcastState(player.playerState);
    // Resolving the window here warms the next track's cover while the
    // current one plays, so it is already cached when its turn comes.
    unawaited(_warmArtwork(index, _playlistRequest));
  }

  AudioProcessingState _audioProcessingState(ProcessingState state) {
    return switch (state) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.loading,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };
  }
}

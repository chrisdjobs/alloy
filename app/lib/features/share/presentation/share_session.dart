import 'dart:async';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/lyrics_provider_ref.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/share/domain/share_card.dart';
import 'package:alloy/features/share/domain/share_card_labels.dart';
import 'package:alloy/features/share/domain/share_card_preview.dart';
import 'package:alloy/features/share/domain/share_config.dart';
import 'package:alloy/features/share/domain/share_file_saver.dart';
import 'package:alloy/features/share/domain/share_format.dart';
import 'package:alloy/features/share/domain/share_service.dart';
import 'package:alloy/features/share/domain/share_service_ref.dart';
import 'package:alloy/features/share/domain/share_style.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'share_session.g.dart';

/// Result of a share, save or copy action.
enum ShareActionOutcome {
  /// The platform sheet opened, the file was saved or the text was copied.
  done,

  /// The card or the audio could not be built, or the platform refused.
  failed,

  /// The listener asked for audio and the track could not provide it.
  noAudio,

  /// Another action is still running; nothing was attempted.
  busy,
}

/// Editor state of the share screen of one track.
///
/// The preview is rendered by the same service that exports the file, so what
/// the listener sees is what gets shared. Renders are debounced and stale
/// results are dropped, so dragging a time control never paints an old card.
@riverpod
class ShareSession extends _$ShareSession {
  /// Width of the preview render; height follows the chosen format.
  static const int _previewWidth = 720;

  /// Wait after the last change before rendering again.
  static const Duration _renderDelay = Duration(milliseconds: 160);

  /// Shortest segment the time controls allow.
  static const Duration minSegment = Duration(seconds: 1);

  /// How far before the playback position the segment starts when the share
  /// screen opens.
  static const Duration _positionLeadIn = Duration(seconds: 2);

  /// Longest default segment; matches the 30 s preset.
  static const Duration _defaultSegment = Duration(seconds: 30);

  late final Track _track;
  Future<void>? _loadFuture;
  var _alive = true;
  var _ready = false;

  /// Generation of the running render, so older results are dropped.
  var _renderGeneration = 0;
  Timer? _renderTimer;

  @override
  ShareState build(Track track) {
    _track = track;
    ref.onDispose(() {
      _alive = false;
      _renderTimer?.cancel();
    });

    final duration = track.duration;
    final end = duration == null || duration > _defaultSegment
        ? _defaultSegment
        : duration;
    _loadFuture = Future<void>.microtask(_load);
    unawaited(_loadFuture);
    // Audio starts off until the load confirms the track can provide it; a tap
    // on Share before that must not promise an attachment that cannot exist.
    return ShareState(config: ShareConfig(end: end, withAudio: false));
  }

  /// Localized strings drawn on the card, refreshed when the locale changes.
  ///
  /// The renderer has no `BuildContext`, so the screen hands the labels over
  /// instead of the notifier reaching for the l10n bundle.
  void updateLabels({required String tagline}) {
    final quality = _quality;
    final current = state.labels;
    if (current.tagline == tagline && current.quality == quality) return;
    state = state.copyWith(
      labels: ShareCardLabels(tagline: tagline, quality: quality),
    );
    if (_ready) _scheduleRender();
  }

  /// Lyrics the card draws for [config] out of [synced].
  ///
  /// An explicit range wins. Otherwise every line that starts inside the
  /// chosen segment is drawn, so the count follows the segment length instead
  /// of a fixed cap.
  List<LyricLine> _linesFor(ShareConfig config, List<LyricLine> synced) {
    if (synced.isEmpty) return const <LyricLine>[];
    if (config.hasLineRange) {
      final first = config.firstLine.clamp(0, synced.length - 1);
      final last = config.lastLine.clamp(first, synced.length - 1);
      return synced.sublist(first, last + 1);
    }
    final start = config.start;
    final end = config.end;
    final lines = <LyricLine>[];
    for (final line in synced) {
      if (line.start >= end) break;
      if (line.start < start) continue;
      lines.add(line);
    }
    return lines;
  }

  /// Picks the card template.
  void setCard(ShareCard card) => _update(state.config.copyWith(card: card));

  /// Picks the card shape.
  void setFormat(ShareFormat format) =>
      _update(state.config.copyWith(format: format));

  /// Picks the background treatment.
  void setStyle(ShareStyle style) =>
      _update(state.config.copyWith(style: style));

  /// Turns the audio attachment on or off.
  ///
  /// Only the stretch travels, so turning audio back on trims an explicit line
  /// range that reaches past its end.
  void setWithAudio(bool value) {
    if (value && !state.canExtractAudio) return;
    final config = state.config;
    if (!value || !config.hasLineRange) {
      _update(config.copyWith(withAudio: value));
      return;
    }
    final synced = state.lyrics;
    if (synced.isEmpty) {
      _update(config.copyWith(withAudio: value, clearLineRange: true));
      return;
    }
    var last = config.lastLine.clamp(0, synced.length - 1);
    while (last > config.firstLine && synced[last].start >= config.end) {
      last--;
    }
    _update(config.copyWith(withAudio: value, lastLine: last));
  }

  /// Anchors the segment to [position], where playback currently is.
  ///
  /// The segment starts a couple of seconds before the listener and keeps the
  /// chosen cap, clamped to the track. This is a time choice, so an explicit
  /// line range is dropped and the lines follow the segment again.
  void startFromPosition(Duration position) {
    final config = state.config;
    final duration = _track.duration;
    var start = position - _positionLeadIn;
    if (start < Duration.zero) start = Duration.zero;
    var end = start + config.segmentCap;
    if (duration != null && end > duration) {
      end = duration;
      start = end - config.segmentCap;
      if (start < Duration.zero) start = Duration.zero;
    }
    if (end - start < minSegment) {
      end = start + minSegment;
      if (duration != null && end > duration) end = duration;
    }
    _update(config.copyWith(start: start, end: end, clearLineRange: true));
  }

  /// Applies one of the 10, 15 or 30 second presets.
  ///
  /// The segment takes the whole preset length unless the track is shorter;
  /// when the current start leaves no room, it moves back to fit.
  void setSegmentCap(Duration cap) {
    final config = state.config;
    final duration = _track.duration;
    var start = config.start;
    var end = start + cap;
    if (duration != null && end > duration) {
      end = duration;
      start = end - cap;
      if (start < Duration.zero) start = Duration.zero;
    }
    if (end - start < minSegment) {
      end = start + minSegment;
      if (duration != null && end > duration) end = duration;
    }
    _update(
      config.copyWith(segmentCap: cap, start: start, end: end),
      dropLineRange: true,
    );
  }

  /// Moves the whole segment so it starts at [start], keeping its length.
  void moveSegment(Duration start) {
    final config = state.config;
    final length = config.length;
    var next = start;
    if (next < Duration.zero) next = Duration.zero;
    final duration = _track.duration;
    if (duration != null && next + length > duration) {
      next = duration - length;
      if (next < Duration.zero) next = Duration.zero;
    }
    if (next == config.start) return;
    _update(
      config.copyWith(start: next, end: next + length),
      dropLineRange: true,
    );
  }

  /// Moves the start of the segment to [time], keeping its end.
  ///
  /// The segment never gets shorter than one second nor longer than the cap.
  void setSegmentStart(Duration time) {
    final config = state.config;
    final start = _clampStart(time, config.end);
    if (start == config.start) return;
    _update(config.copyWith(start: start), dropLineRange: true);
  }

  /// Moves the end of the segment to [time], keeping its start.
  ///
  /// The segment never gets shorter than one second nor longer than the cap.
  void setSegmentEnd(Duration time) {
    final config = state.config;
    final end = _clampEnd(time, config.start);
    if (end == config.end) return;
    _update(config.copyWith(end: end), dropLineRange: true);
  }

  Duration _clampStart(Duration start, Duration end) {
    final duration = _track.duration;
    var value = start;
    final earliest = end - state.config.segmentCap;
    if (value < earliest) value = earliest;
    final latest = end - minSegment;
    if (value > latest) value = latest;
    if (duration != null && value > duration - minSegment) {
      value = duration - minSegment;
    }
    if (value < Duration.zero) value = Duration.zero;
    return value;
  }

  Duration _clampEnd(Duration end, Duration start) {
    final duration = _track.duration;
    var value = end;
    final earliest = start + minSegment;
    if (value < earliest) value = earliest;
    final latest = start + state.config.segmentCap;
    if (value > latest) value = latest;
    if (duration != null && value > duration) value = duration;
    if (value < earliest) value = earliest;
    return value;
  }

  /// Draws only the lyric lines between [first] and [last].
  ///
  /// The range never leaves the loaded lyrics. Choosing lines also moves the
  /// time: the segment starts at the first chosen line, so a listener at the
  /// beginning can pick lines from the middle and the audio follows. When the
  /// audio travels with the card, lines that start past the segment end are
  /// dropped so both cover the same stretch; a card without audio keeps every
  /// chosen line.
  void setLineRange(int first, int last) {
    final synced = state.lyrics;
    if (synced.isEmpty) return;
    var from = first.clamp(0, synced.length - 1);
    var to = last.clamp(0, synced.length - 1);
    if (to < from) {
      final swap = from;
      from = to;
      to = swap;
    }
    final segment = _segmentStartingAt(synced[from].start);
    if (state.config.withAudio) {
      while (to > from && synced[to].start >= segment.end) {
        to--;
      }
    }
    _update(segment.copyWith(firstLine: from, lastLine: to));
  }

  /// The current segment moved so it starts at [start], keeping its length.
  ///
  /// Near the end of the track it shifts back to fit, and it never gets
  /// shorter than [minSegment].
  ShareConfig _segmentStartingAt(Duration start) {
    final config = state.config;
    final duration = _track.duration;
    final length = config.length;
    var from = start;
    var to = from + length;
    if (duration != null && to > duration) {
      to = duration;
      from = to - length;
      if (from < Duration.zero) from = Duration.zero;
    }
    if (to - from < minSegment) {
      to = from + minSegment;
      if (duration != null && to > duration) to = duration;
    }
    return config.copyWith(start: from, end: to);
  }

  /// Marks the lyric line being heard while the share is edited.
  ///
  /// Only the lyrics card can mark a line. The preview draws the highlight as
  /// live text, so it lands with the sound without rasterizing the card again.
  void setActiveLine(int? line) {
    final live = state.config.card == ShareCard.lyrics;
    final next = live && line != null && line >= 0 && line < state.lines.length
        ? line
        : null;
    if (next == state.activeLine) return;
    state = state.copyWith(activeLine: next, clearActiveLine: next == null);
  }

  /// Goes back to the lines that fall inside the chosen segment.
  void clearLineRange() {
    if (!state.config.hasLineRange) return;
    _update(state.config.copyWith(clearLineRange: true));
  }

  /// Builds the card and opens the platform share sheet with it.
  ///
  /// Android sends one video that carries the audio segment; the platforms
  /// without an encoder send the card and, when it travels, its audio.
  Future<ShareActionOutcome> share() async {
    if (state.busy) return ShareActionOutcome.busy;
    state = state.copyWith(busy: true);
    await _awaitLoaded();
    if (!_alive) return ShareActionOutcome.busy;
    final config = state.config;
    final prepared = await _prepare(config);
    if (prepared == null) return ShareActionOutcome.failed;
    if (config.withAudio && !prepared.hasAudio) {
      state = state.copyWith(busy: false);
      return ShareActionOutcome.noAudio;
    }
    return await _shareFiles(prepared);
  }

  /// Saves the card as a video where the listener can find it.
  ///
  /// Platforms without a video encoder save the image and the audio segment
  /// instead, and the state reports where each one landed.
  Future<ShareActionOutcome> save() async {
    if (state.busy) return ShareActionOutcome.busy;
    state = state.copyWith(busy: true);
    await _awaitLoaded();
    if (!_alive) return ShareActionOutcome.busy;
    final config = state.config;
    final prepared = await _prepare(config);
    if (prepared == null) return ShareActionOutcome.failed;
    if (config.withAudio && !prepared.hasAudio) {
      state = state.copyWith(busy: false);
      return ShareActionOutcome.noAudio;
    }
    final Result<ShareSavedFiles> saved;
    try {
      saved = await ref.read(shareServiceProvider).save(prepared);
    } on Object catch (error, stackTrace) {
      Logger.error(
        'Could not save the share of ${_track.id}',
        error: error,
        stackTrace: stackTrace,
      );
      if (_alive) state = state.copyWith(busy: false);
      return ShareActionOutcome.failed;
    }
    if (!_alive) return ShareActionOutcome.busy;
    final files = saved.valueOrNull;
    if (files == null) {
      state = state.copyWith(busy: false);
      return ShareActionOutcome.failed;
    }
    state = state.copyWith(
      busy: false,
      savedPath: files.video ?? files.image,
      savedAudioPath: files.audio,
      clearSavedAudioPath: files.audio == null,
    );
    return ShareActionOutcome.done;
  }

  /// Waits for the initial load of lyrics and audio support.
  ///
  /// An action must see the resolved configuration: before the load ends,
  /// audio is off and the segment still has its default window, so preparing
  /// early would drop the attachment or cut the wrong stretch.
  Future<void> _awaitLoaded() async {
    try {
      await _loadFuture;
    } on Object catch (error, stackTrace) {
      Logger.error(
        'Could not load the share of ${_track.id}',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<ShareArtifacts?> _prepare(ShareConfig config) async {
    try {
      final result = await ref
          .read(shareServiceProvider)
          .prepare(
            track: _track,
            config: config,
            labels: state.labels,
            lines: state.lines,
            // The image fallback keeps the window that is on screen when
            // sharing; on Android the active line follows the segment.
            activeLine: state.activeLine,
          );
      if (!_alive) return null;
      final artifacts = result.valueOrNull;
      if (artifacts == null) {
        state = state.copyWith(busy: false);
        return null;
      }
      return artifacts;
    } on Object catch (error, stackTrace) {
      // Preparing crosses the video encoder and the platform channel; an
      // unexpected error must still clear the busy flag of the screen.
      Logger.error(
        'Could not prepare the share of ${_track.id}',
        error: error,
        stackTrace: stackTrace,
      );
      if (_alive) state = state.copyWith(busy: false);
      return null;
    }
  }

  Future<ShareActionOutcome> _shareFiles(ShareArtifacts artifacts) async {
    try {
      final result = await ref
          .read(shareServiceProvider)
          .share(artifacts, text: _shareText());
      if (!_alive) return ShareActionOutcome.busy;
      state = state.copyWith(busy: false);
      return result.isOk ? ShareActionOutcome.done : ShareActionOutcome.failed;
    } on Object catch (error, stackTrace) {
      Logger.error(
        'Could not share ${_track.id}',
        error: error,
        stackTrace: stackTrace,
      );
      if (_alive) state = state.copyWith(busy: false);
      return ShareActionOutcome.failed;
    }
  }

  /// Text the copy action puts on the clipboard.
  String _shareText() {
    final artist = _track.artist?.trim();
    final heading = artist == null || artist.isEmpty
        ? _track.title
        : '${_track.title} — $artist';
    final lyrics = state.config.card == ShareCard.lyrics
        ? [
            for (final line in state.lines)
              if (line.text.trim().isNotEmpty) line.text.trim(),
          ]
        : const <String>[];
    return [heading, ...lyrics].join('\n');
  }

  /// Loads the lyrics and checks whether the track can provide audio.
  Future<void> _load() async {
    _ready = true;
    final service = ref.read(shareServiceProvider);
    final lyricsFuture = ref.read(lyricsProvider).lyricsFor(_track);
    final audioFuture = service.canExtractAudio(_track);
    unawaited(_render());

    final lyrics = await lyricsFuture;
    if (!_alive) return;
    final canAudio = await audioFuture;
    if (!_alive) return;

    final synced = lyrics.valueOrNull?.synced ?? const <LyricLine>[];
    var config = state.config.copyWith(withAudio: canAudio);
    // A lyrics card without lines would be an empty cover with extra steps;
    // the template also disappears from the picker.
    if (synced.isEmpty && config.card == ShareCard.lyrics) {
      config = config.copyWith(card: ShareCard.cover, clearLineRange: true);
    }
    state = state.copyWith(
      lyrics: synced,
      lines: _linesFor(config, synced),
      loadingLyrics: false,
      canExtractAudio: canAudio,
      config: config,
    );
    unawaited(_render());
  }

  /// Publishes [config] and the lines it draws.
  ///
  /// [dropLineRange] clears an explicit line range first, but only while audio
  /// travels: the card has to follow the stretch then. A card without audio
  /// keeps the lines the listener chose while the preview moves.
  void _update(ShareConfig config, {bool dropLineRange = false}) {
    final next = dropLineRange && config.hasLineRange && config.withAudio
        ? config.copyWith(clearLineRange: true)
        : config;
    state = state.copyWith(
      config: next,
      lines: _linesFor(next, state.lyrics),
      clearActiveLine: true,
    );
    _scheduleRender();
  }

  void _scheduleRender() {
    _renderTimer?.cancel();
    _renderTimer = Timer(_renderDelay, () => unawaited(_render()));
  }

  /// Draws the card background again.
  Future<void> _render() async {
    _renderTimer?.cancel();
    final generation = ++_renderGeneration;
    state = state.copyWith(rendering: true);
    final result = await ref
        .read(shareServiceProvider)
        .renderCard(
          track: _track,
          config: state.config,
          width: _previewWidth,
          labels: state.labels,
          lines: state.lines,
        );
    if (!_alive || generation != _renderGeneration) return;
    final frame = result.valueOrNull;
    if (frame == null) {
      Logger.warning('Could not draw the share card of ${_track.id}');
    }
    state = state.copyWith(preview: frame, rendering: false);
  }

  /// Technical line of the file, such as `44.1 kHz · 320 kbps · MP3`.
  String? get _quality {
    final parts = <String>[];
    final rate = _track.sampleRateHz;
    if (rate != null && rate > 0) {
      parts.add('${(rate / 1000).toStringAsFixed(1)} kHz');
    }
    final bitrate = _track.bitrateKbps;
    if (bitrate != null && bitrate > 0) parts.add('$bitrate kbps');
    final format = _track.format?.trim().toUpperCase();
    if (format != null && format.isNotEmpty) parts.add(format);
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

/// Values of [ShareSession].
final class ShareState {
  /// Creates the state of a freshly opened share screen.
  const new({
    required this.config,
    this.labels = const ShareCardLabels(),
    this.lyrics = const <LyricLine>[],
    this.lines = const <LyricLine>[],
    this.activeLine,
    this.loadingLyrics = true,
    this.canExtractAudio = false,
    this.preview,
    this.rendering = false,
    this.busy = false,
    this.savedPath,
    this.savedAudioPath,
  });

  /// Listener choices.
  final ShareConfig config;

  /// Localized strings the card draws.
  final ShareCardLabels labels;

  /// Synced lyrics of the track; empty while loading or when it has none.
  final List<LyricLine> lyrics;

  /// Lines the card draws: the chosen range or those inside the segment.
  final List<LyricLine> lines;

  /// Index in [lines] of the line being heard in the editor, or null when
  /// nothing is sounding or the card is not the lyrics one.
  final int? activeLine;

  /// Range of [lyrics] covered by [lines], or `(-1, -1)` when there is none.
  ///
  /// The picker starts from it, so it opens on the lines the card is drawing
  /// instead of at the top of the track.
  ({int first, int last}) get lineRange {
    if (config.hasLineRange) {
      return (first: config.firstLine, last: config.lastLine);
    }
    if (lines.isEmpty) return (first: -1, last: -1);
    final first = lyrics.indexOf(lines.first);
    final last = lyrics.indexOf(lines.last);
    return first < 0 || last < first
        ? (first: -1, last: -1)
        : (first: first, last: last);
  }

  /// Whether the lyrics are still being resolved.
  final bool loadingLyrics;

  /// Whether the track can provide an MP3 segment.
  final bool canExtractAudio;

  /// Latest rendered card layers, or null before the first render.
  final ShareCardPreview? preview;

  /// Whether a newer preview is being drawn.
  final bool rendering;

  /// Whether a share or save action is running.
  final bool busy;

  /// Location of the last saved share file: the video when the platform
  /// encodes one, the card image otherwise.
  final String? savedPath;

  /// Location of the last saved audio segment, when the share carried one.
  final String? savedAudioPath;

  /// Returns a copy with the given values replaced.
  ShareState copyWith({
    ShareConfig? config,
    ShareCardLabels? labels,
    List<LyricLine>? lyrics,
    List<LyricLine>? lines,
    int? activeLine,
    bool clearActiveLine = false,
    bool? loadingLyrics,
    bool? canExtractAudio,
    ShareCardPreview? preview,
    bool? rendering,
    bool? busy,
    String? savedPath,
    String? savedAudioPath,
    bool clearSavedAudioPath = false,
  }) {
    return ShareState(
      config: config ?? this.config,
      labels: labels ?? this.labels,
      lyrics: lyrics ?? this.lyrics,
      lines: lines ?? this.lines,
      activeLine: clearActiveLine ? null : (activeLine ?? this.activeLine),
      loadingLyrics: loadingLyrics ?? this.loadingLyrics,
      canExtractAudio: canExtractAudio ?? this.canExtractAudio,
      preview: preview ?? this.preview,
      rendering: rendering ?? this.rendering,
      busy: busy ?? this.busy,
      savedPath: savedPath ?? this.savedPath,
      savedAudioPath: clearSavedAudioPath
          ? null
          : (savedAudioPath ?? this.savedAudioPath),
    );
  }
}

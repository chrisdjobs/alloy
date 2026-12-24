import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

/// Downloads the audio stream of a YouTube Music track through yt-dlp.
///
/// YouTube only serves its audio through signed, throttled URLs that client
/// libraries can no longer extract; the real yt-dlp handles those transforms
/// and updates its extractors without an app release. Downloads keep the
/// native M4A stream, so nothing is transcoded and the magic-byte check of the
/// downloader applies unchanged.
abstract interface class YoutubeAudioDownloader {
  /// Downloads the audio of [watchUrl] into [outputPath].
  ///
  /// [taskId] identifies the request so [cancel] can stop it. [onProgress]
  /// receives the downloaded and total bytes, with a zero total while the
  /// server has not reported a size.
  ///
  /// Returns the absolute path of the finished file, which is [outputPath].
  Future<String> downloadAudio({
    required String watchUrl,
    required String outputPath,
    required String taskId,
    void Function(int received, int total)? onProgress,
  });

  /// Stops the download identified by [taskId], if it is still running.
  Future<void> cancel(String taskId);
}

/// The downloader could not extract or fetch the track.
final class YoutubeDownloadException implements Exception {
  /// Creates a failure with a [message] and optional technical [details].
  const new(this.message, {this.details});

  /// Human readable reason of the failure.
  final String message;

  /// Extra diagnostic output from yt-dlp, when available.
  final String? details;

  @override
  String toString() {
    final suffix = details == null ? '' : '\n$details';
    return 'YoutubeDownloadException: $message$suffix';
  }
}

/// The download was stopped because the listener cancelled the request.
final class YoutubeDownloadCancelledException implements Exception {
  /// Creates the cancellation marker.
  const new();

  @override
  String toString() => 'YoutubeDownloadCancelledException';
}

/// [YoutubeAudioDownloader] for platforms without yt-dlp.
final class UnsupportedYoutubeAudioDownloader
    implements YoutubeAudioDownloader {
  /// Creates the unsupported downloader.
  const new();

  @override
  Future<String> downloadAudio({
    required String watchUrl,
    required String outputPath,
    required String taskId,
    void Function(int received, int total)? onProgress,
  }) async {
    throw const YoutubeDownloadException(
      'Downloading from YouTube Music is not supported on this platform',
    );
  }

  @override
  Future<void> cancel(String taskId) async {}
}

/// [YoutubeAudioDownloader] backed by the `com.dynamjobs.alloy/youtube_audio`
/// channel.
///
/// Android runs yt-dlp on device with the bundled Python runtime of
/// youtubedl-android; progress events arrive on an event channel tagged with
/// the task id.
final class MethodChannelYoutubeAudioDownloader
    implements YoutubeAudioDownloader {
  /// Creates the channel-backed downloader.
  new();

  static const _channel = MethodChannel('com.dynamjobs.alloy/youtube_audio');
  static const _progressChannel = EventChannel(
    'com.dynamjobs.alloy/youtube_audio/progress',
  );

  StreamSubscription<dynamic>? _progressSubscription;
  final Map<String, void Function(int received, int total)> _listeners = {};

  /// Releases the progress stream subscription.
  void dispose() {
    unawaited(_progressSubscription?.cancel());
    _progressSubscription = null;
    _listeners.clear();
  }

  void _ensureProgressStream() {
    _progressSubscription ??= _progressChannel.receiveBroadcastStream().listen(
      _onProgressEvent,
    );
  }

  void _onProgressEvent(dynamic event) {
    if (event is! Map) return;
    final taskId = event['taskId'];
    final listener = taskId is String ? _listeners[taskId] : null;
    if (listener == null) return;
    final received = event['received'];
    final total = event['total'];
    listener(
      received is num ? received.toInt() : 0,
      total is num ? total.toInt() : 0,
    );
  }

  @override
  Future<String> downloadAudio({
    required String watchUrl,
    required String outputPath,
    required String taskId,
    void Function(int received, int total)? onProgress,
  }) async {
    if (onProgress != null) {
      _ensureProgressStream();
      _listeners[taskId] = onProgress;
    }
    try {
      final path = await _channel.invokeMethod<String>('downloadAudio', {
        'watchUrl': watchUrl,
        'outputPath': outputPath,
        'taskId': taskId,
      });
      if (path == null || path.isEmpty) {
        throw const YoutubeDownloadException(
          'yt-dlp finished without returning a file path',
        );
      }
      return path;
    } on PlatformException catch (error) {
      if (error.code == 'CANCELLED') {
        throw const YoutubeDownloadCancelledException();
      }
      throw YoutubeDownloadException(
        error.message ?? 'yt-dlp could not download the track',
        details: error.details?.toString(),
      );
    } on MissingPluginException {
      throw const YoutubeDownloadException(
        'The YouTube downloader is not available on this device',
      );
    } finally {
      _listeners.remove(taskId);
    }
  }

  @override
  Future<void> cancel(String taskId) async {
    try {
      await _channel.invokeMethod<bool>('cancel', {'taskId': taskId});
    } on PlatformException {
      // The task already stopped; nothing left to cancel.
    } on MissingPluginException {
      // No channel on this host.
    }
  }
}

/// [YoutubeAudioDownloader] backed by the system `yt-dlp` binary.
///
/// Linux has no bundled Python runtime, so the app uses the `yt-dlp` package
/// installed on the system. The binary is looked up on `PATH` and in the usual
/// system locations; when it is missing the download fails with a clear reason
/// and the rest of Fetch keeps working.
final class ProcessYoutubeAudioDownloader implements YoutubeAudioDownloader {
  /// Creates the process-backed downloader.
  ///
  /// [executables] are tried in order until one starts.
  new({
    this.executables = const [
      'yt-dlp',
      '/usr/bin/yt-dlp',
      '/usr/local/bin/yt-dlp',
      '/usr/sbin/yt-dlp',
    ],
  });

  /// Binary names or paths tried in order until one starts.
  final List<String> executables;

  final Map<String, Process> _processes = {};

  static const _progressTemplate =
      'download:ALLOY %(progress.downloaded_bytes)s '
      '%(progress.total_bytes)s';
  static final _progressLine = RegExp(r'^ALLOY (\d+) (\d+|NA|None)\b');

  @override
  Future<String> downloadAudio({
    required String watchUrl,
    required String outputPath,
    required String taskId,
    void Function(int received, int total)? onProgress,
  }) async {
    if (_processes.containsKey(taskId)) {
      throw const YoutubeDownloadException(
        'A download with that task id is already running',
      );
    }
    final process = await _start(watchUrl: watchUrl, outputPath: outputPath);
    _processes[taskId] = process;
    final stdoutDone = process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .forEach((line) => _emitProgress(line, onProgress));
    final stderrDone = process.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .join('\n');
    var completed = false;
    try {
      final exitCode = await process.exitCode;
      await stdoutDone;
      final errorOutput = (await stderrDone).trim();
      if (!_processes.containsKey(taskId)) {
        throw const YoutubeDownloadCancelledException();
      }
      if (exitCode != 0) {
        throw YoutubeDownloadException(
          'yt-dlp could not download the track',
          details: errorOutput.isEmpty ? null : errorOutput,
        );
      }
      if (!File(outputPath).existsSync()) {
        throw const YoutubeDownloadException(
          'yt-dlp finished without writing an audio file',
        );
      }
      completed = true;
      return outputPath;
    } finally {
      _processes.remove(taskId);
      _deleteQuietly('$outputPath.part');
      if (!completed) _deleteQuietly(outputPath);
    }
  }

  @override
  Future<void> cancel(String taskId) async {
    final process = _processes.remove(taskId);
    if (process == null) return;
    process.kill();
  }

  Future<Process> _start({
    required String watchUrl,
    required String outputPath,
  }) async {
    Object? lastError;
    for (final executable in executables) {
      try {
        File(outputPath).parent.createSync(recursive: true);
        return await Process.start(executable, [
          '--no-playlist',
          '--newline',
          '--progress-template',
          _progressTemplate,
          '-f',
          'bestaudio[ext=m4a]',
          '-o',
          _escapeTemplate(outputPath),
          watchUrl,
        ]);
      } on ProcessException catch (error) {
        lastError = error;
      }
    }
    throw YoutubeDownloadException(
      'yt-dlp is not installed; install it to download from YouTube Music',
      details: lastError?.toString(),
    );
  }

  void _emitProgress(
    String line,
    void Function(int received, int total)? onProgress,
  ) {
    if (onProgress == null) return;
    final match = _progressLine.firstMatch(line);
    if (match == null) return;
    final received = int.tryParse(match.group(1)!) ?? 0;
    final total = int.tryParse(match.group(2)!) ?? 0;
    onProgress(received, total);
  }

  /// yt-dlp reads `%` in the output path as a template field; a literal `%`
  /// character in a song title must be doubled.
  String _escapeTemplate(String path) => path.replaceAll('%', '%%');

  void _deleteQuietly(String path) {
    try {
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    } on FileSystemException {
      // Best effort cleanup.
    }
  }
}

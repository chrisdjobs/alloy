import 'dart:async';
import 'dart:typed_data';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/lossless_file_store.dart';
import 'package:alloy/core/platform/youtube_audio_downloader.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:alloy/models/download_result.dart';
import 'package:alloy/utils/audio_validator.dart';
import 'package:dio/dio.dart';
import 'package:haudiotagger/haudiotagger.dart';
import 'package:lrc_parser/lrc_parser.dart';
import 'package:path/path.dart' as p;

/// Writes [tag] into the audio file at [path].
typedef TagWriter = Future<void> Function(String path, Tag tag);

const _cancelledResult = DownloadResult(
  success: false,
  failureKind: DownloadFailureKind.cancelled,
);

/// Downloads an audio stream, embeds its metadata and leaves the file ready to
/// play in the output folder.
///
/// The caller resolves the audio URL, the cover URL and the lyrics; this class
/// never talks to a catalog API. All inputs are plain values so the downloader
/// behaves the same on Android, Linux and desktop.
final class LosslessDownloader {
  /// Creates a downloader.
  ///
  /// `files` performs the file work, `dio` carries the HTTP requests,
  /// `writeTags` writes the metadata, `retryDelay` is the first wait between
  /// network retries, doubled on each following attempt, and
  /// `youtubeDownloader` fetches tracks whose URL points to YouTube (they are
  /// never plain audio files).
  new({
    required this._files,
    Dio? dio,
    TagWriter? writeTags,
    this._retryDelay = const Duration(milliseconds: 500),
    Duration timeout = const Duration(seconds: 30),
    this._youtubeDownloader = const UnsupportedYoutubeAudioDownloader(),
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: timeout,
               receiveTimeout: timeout,
               sendTimeout: timeout,
             ),
           ),
       _writeTags = writeTags ?? Haudiotagger.write;

  final LosslessFileStore _files;
  final Dio _dio;
  final TagWriter _writeTags;
  final YoutubeAudioDownloader _youtubeDownloader;
  final Duration _retryDelay;

  /// First try plus two retries on network failures.
  static const _maxAttempts = 3;

  /// Downloads the audio at [audioUrl], tags it in [stagingDirectory] and
  /// publishes it into the public Downloads folder.
  ///
  /// [downloadFolder] overrides where the file lands with the folder chosen in
  /// settings; [publishSubDirectory] places it in a nested folder inside
  /// `Alloy`, such as an album folder.
  ///
  /// The audio lands in a `.part` file first and is renamed to the extension
  /// of [format] once its magic bytes prove the stream is that container, so a
  /// server that answers with an HTML error page never leaves a broken file
  /// behind. A failed cover or empty lyrics only add a warning; a failed
  /// metadata write keeps the downloaded audio and reports the partial
  /// success.
  Future<DownloadResult> downloadAndTag({
    required String audioUrl,
    required DownloadAudioFormat format,
    required String coverUrl,
    required String lrcContent,
    required Map<String, String> tags,
    required String stagingDirectory,
    String? downloadFolder,
    String? publishSubDirectory,
    CancelToken? cancelToken,
    void Function(int received, int total)? onProgress,
  }) async {
    final trimmedAudio = audioUrl.trim();
    if (trimmedAudio.isEmpty) {
      Logger.warning('Could not download the audio: the audio URL is empty');
      return const DownloadResult(
        success: false,
        errorMessage: 'The audio URL is empty',
        failureKind: DownloadFailureKind.invalidInput,
      );
    }

    final warnings = <DownloadWarning>[];
    final baseName = _baseName(tags);
    final partPath = p.join(stagingDirectory, '$baseName.part');
    final audioPath = p.join(stagingDirectory, '$baseName.${format.extension}');

    try {
      await _files.ensureDirectory(stagingDirectory);
      if (_isYoutubeUrl(trimmedAudio)) {
        await _downloadYoutubeAudio(
          url: trimmedAudio,
          savePath: partPath,
          cancelToken: cancelToken,
          onProgress: onProgress,
        );
      } else {
        await _downloadAudio(
          url: trimmedAudio,
          savePath: partPath,
          cancelToken: cancelToken,
          onProgress: onProgress,
        );
      }

      final head = await _files.readHead(partPath);
      if (head == null || !AudioValidator.hasMagic(format, head)) {
        await _files.delete(partPath);
        final markup = head != null && AudioValidator.looksLikeMarkup(head);
        final errorMessage = markup
            ? 'The server answered with an HTML page instead of audio'
            : 'The downloaded file is not a valid ${format.label} stream';
        Logger.warning(
          'Could not validate the downloaded audio: $errorMessage',
        );
        return DownloadResult(
          success: false,
          errorMessage: errorMessage,
          failureKind: DownloadFailureKind.notAudio,
        );
      }

      final cover = await _downloadCover(
        coverUrl,
        warnings,
        cancelToken: cancelToken,
      );
      final lyrics = _prepareLyrics(lrcContent, warnings);
      if (cancelToken?.isCancelled ?? false) {
        await _files.delete(partPath);
        return _cancelledResult;
      }

      await _files.replace(from: partPath, to: audioPath);

      final tag = _buildTag(tags: tags, cover: cover, lyrics: lyrics);
      try {
        await _writeTags(audioPath, tag);
      } on Object catch (error, stackTrace) {
        // The audio is already saved; keep it and report the partial result.
        Logger.error(
          'Could not write the audio tags',
          error: error,
          stackTrace: stackTrace,
        );
        warnings.add(DownloadWarning.metadataFailed);
      }

      if (cancelToken?.isCancelled ?? false) {
        await _files.delete(audioPath);
        return _cancelledResult;
      }

      final size = await _files.sizeOf(audioPath);
      final String published;
      try {
        published = await _files.publish(
          sourcePath: audioPath,
          fileName: p.basename(audioPath),
          mimeType: format.mimeType,
          downloadFolder: downloadFolder,
          subDirectory: publishSubDirectory,
        );
      } on Object catch (error, stackTrace) {
        await _files.delete(audioPath);
        Logger.error(
          'Could not publish the download to the public folder',
          error: error,
          stackTrace: stackTrace,
        );
        return DownloadResult(
          success: false,
          errorMessage: error.toString(),
          failureKind: DownloadFailureKind.fileSystem,
        );
      }
      // A store that publishes in place leaves the staged file as the result.
      if (published != audioPath) await _files.delete(audioPath);
      return DownloadResult(
        success: true,
        filePath: published,
        fileSizeBytes: size,
        warnings: List.unmodifiable(warnings),
      );
    } on YoutubeDownloadCancelledException {
      await _files.delete(partPath);
      await _files.delete('$partPath.part');
      return _cancelledResult;
    } on YoutubeDownloadException catch (error, stackTrace) {
      await _files.delete(partPath);
      await _files.delete('$partPath.part');
      Logger.error(
        'Could not download the YouTube audio',
        error: error,
        stackTrace: stackTrace,
      );
      return DownloadResult(
        success: false,
        errorMessage: error.details == null
            ? error.message
            : '${error.message}: ${error.details}',
        failureKind: DownloadFailureKind.network,
      );
    } on DioException catch (error, stackTrace) {
      await _files.delete(partPath);
      if (error.type == DioExceptionType.cancel ||
          CancelToken.isCancel(error)) {
        return _cancelledResult;
      }
      Logger.error(
        'Could not download the audio',
        error: error,
        stackTrace: stackTrace,
      );
      return DownloadResult(
        success: false,
        errorMessage: _dioMessage(error),
        failureKind: DownloadFailureKind.network,
      );
    } on Exception catch (error, stackTrace) {
      await _files.delete(partPath);
      Logger.error(
        'Could not save the download',
        error: error,
        stackTrace: stackTrace,
      );
      return DownloadResult(
        success: false,
        errorMessage: error.toString(),
        failureKind: DownloadFailureKind.fileSystem,
      );
    } on Object catch (error, stackTrace) {
      await _files.delete(partPath);
      Logger.error(
        'Could not finish the download',
        error: error,
        stackTrace: stackTrace,
      );
      return DownloadResult(
        success: false,
        errorMessage: error.toString(),
        failureKind: DownloadFailureKind.unknown,
      );
    }
  }

  /// Whether [url] is a YouTube page that yt-dlp has to resolve, instead of a
  /// direct audio stream.
  bool _isYoutubeUrl(String url) {
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    return host == 'youtu.be' ||
        host == 'youtube.com' ||
        host.endsWith('.youtube.com');
  }

  Future<void> _downloadYoutubeAudio({
    required String url,
    required String savePath,
    required CancelToken? cancelToken,
    void Function(int received, int total)? onProgress,
  }) async {
    if (cancelToken?.isCancelled ?? false) {
      throw const YoutubeDownloadCancelledException();
    }
    final taskId = 'alloy-${DateTime.now().microsecondsSinceEpoch}';
    final cancel = cancelToken?.whenCancel;
    if (cancel != null) {
      unawaited(cancel.then((_) => _youtubeDownloader.cancel(taskId)));
    }
    await _youtubeDownloader.downloadAudio(
      watchUrl: url,
      outputPath: savePath,
      taskId: taskId,
      onProgress: onProgress,
    );
    if (cancelToken?.isCancelled ?? false) {
      throw const YoutubeDownloadCancelledException();
    }
  }

  Future<void> _downloadAudio({
    required String url,
    required String savePath,
    required CancelToken? cancelToken,
    void Function(int received, int total)? onProgress,
  }) {
    return _withRetries(() async {
      await _dio.download(
        url,
        savePath,
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          onProgress?.call(received, total < 0 ? 0 : total);
        },
      );
    });
  }

  Future<Uint8List?> _downloadCover(
    String coverUrl,
    List<DownloadWarning> warnings, {
    required CancelToken? cancelToken,
  }) async {
    final url = coverUrl.trim();
    if (url.isEmpty) return null;
    try {
      final response = await _withRetries(
        () => _dio.get<List<int>>(
          url,
          cancelToken: cancelToken,
          options: Options(responseType: ResponseType.bytes),
        ),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        warnings.add(DownloadWarning.coverSkipped);
        return null;
      }
      return Uint8List.fromList(bytes);
    } on Object catch (error) {
      Logger.warning('Could not download the cover: $error');
      warnings.add(DownloadWarning.coverSkipped);
      return null;
    }
  }

  Future<T> _withRetries<T>(Future<T> Function() action) async {
    var delay = _retryDelay;
    for (var attempt = 1; ; attempt++) {
      try {
        return await action();
      } on DioException catch (error) {
        if (attempt >= _maxAttempts || !_isRetryable(error)) rethrow;
        await Future<void>.delayed(delay);
        delay *= 2;
      }
    }
  }

  bool _isRetryable(DioException error) {
    if (error.type == DioExceptionType.cancel) return false;
    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError => true,
      DioExceptionType.badResponse => (error.response?.statusCode ?? 0) >= 500,
      _ => false,
    };
  }

  String _dioMessage(DioException error) {
    final status = error.response?.statusCode;
    if (status != null) return 'The audio server answered HTTP $status';
    return error.message ?? error.type.name;
  }

  String? _prepareLyrics(String raw, List<DownloadWarning> warnings) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      warnings.add(DownloadWarning.lyricsSkipped);
      return null;
    }
    var hasTimedLines = false;
    try {
      hasTimedLines = LrcParser.parseString(trimmed).lines.isNotEmpty;
    } on Object catch (error) {
      Logger.warning('Could not parse the LRC lyrics: $error');
    }
    if (!hasTimedLines) {
      warnings.add(DownloadWarning.lyricsSkipped);
      return null;
    }
    // Keep the original text so the timestamps reach the tag unchanged.
    return trimmed;
  }

  Tag _buildTag({
    required Map<String, String> tags,
    required Uint8List? cover,
    required String? lyrics,
  }) {
    return Tag(
      title: _text(tags['TITLE']),
      trackArtist: _text(tags['ARTIST']),
      album: _text(tags['ALBUM']),
      albumArtist: _text(tags['ALBUMARTIST']),
      year: _year(tags['DATE']),
      genre: _text(tags['GENRE']),
      trackNumber: _intPrefix(tags['TRACKNUMBER']),
      trackTotal: _intPrefix(tags['TRACKTOTAL']),
      lyrics: lyrics,
      pictures: [
        if (cover != null)
          Picture(
            pictureType: PictureType.coverFront,
            mimeType: _coverMime(cover),
            bytes: cover,
          ),
      ],
    );
  }

  String _baseName(Map<String, String> tags) {
    final artist = tags['ARTIST']?.trim() ?? '';
    final title = tags['TITLE']?.trim() ?? '';
    final raw = switch ((artist.isEmpty, title.isEmpty)) {
      (true, true) => 'download',
      (true, false) => title,
      (false, true) => artist,
      (false, false) => '$artist - $title',
    };
    final safe = raw
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (safe.isEmpty) return 'download';
    return safe.length > 120 ? safe.substring(0, 120).trim() : safe;
  }

  String? _text(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  int? _year(String? value) {
    final text = value?.trim();
    if (text == null || text.isEmpty) return null;
    final match = RegExp(r'\d{4}').firstMatch(text);
    return match == null ? null : int.tryParse(match.group(0)!);
  }

  int? _intPrefix(String? value) {
    final text = value?.trim();
    if (text == null || text.isEmpty) return null;
    final match = RegExp(r'\d+').firstMatch(text);
    return match == null ? null : int.tryParse(match.group(0)!);
  }

  MimeType _coverMime(Uint8List bytes) {
    const pngMagic = [0x89, 0x50, 0x4E, 0x47];
    if (bytes.length >= pngMagic.length) {
      var isPng = true;
      for (var i = 0; i < pngMagic.length; i++) {
        if (bytes[i] != pngMagic[i]) {
          isPng = false;
          break;
        }
      }
      if (isPng) return MimeType.png;
    }
    return MimeType.jpeg;
  }
}

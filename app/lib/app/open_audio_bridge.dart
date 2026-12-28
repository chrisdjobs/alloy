import 'dart:async';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/local_audio_files.dart';
import 'package:alloy/core/platform/open_audio_channel.dart';
import 'package:alloy/features/library/data/local_music_source.dart';
import 'package:alloy/features/library/domain/opened_track.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Platform channel that receives audio files opened from other apps.
///
/// Bootstrap overrides it on Android; other hosts and tests keep the no-op
/// fallback.
final openAudioChannelProvider = Provider<OpenAudioChannel>(
  (ref) => const UnsupportedOpenAudioChannel(),
);

/// Reads the tags of local files opened from other apps.
///
/// Bootstrap overrides it with the platform reader; opened files never reach
/// the library database.
final localAudioFilesProvider = Provider<LocalAudioFiles>(
  (ref) => throw UnimplementedError(
    'localAudioFilesProvider must be overridden during bootstrap',
  ),
);

/// Plays audio files other apps hand to Alloy ("Open with").
///
/// A file replaces the current queue and starts right away; a file that is
/// already in the library plays as its stored track, and any other file plays
/// as an opened track outside the library.
final openAudioBridgeProvider = Provider<void>((ref) {
  final channel = ref.watch(openAudioChannelProvider);
  var disposed = false;
  ref.onDispose(() {
    disposed = true;
    channel.setOpenHandler(null);
  });

  Future<void> open(OpenedAudio audio) async {
    if (disposed) return;
    await _playOpened(ref, audio);
  }

  channel.setOpenHandler(open);
  // A cold start leaves the file waiting in the channel until this bridge runs.
  unawaited(
    channel.takePendingOpen().then((pending) {
      if (pending != null) return open(pending);
      return null;
    }),
  );
});

Future<void> _playOpened(Ref ref, OpenedAudio audio) async {
  final path = audio.path;
  if (path == null) {
    Logger.warning('Opened audio without a file path: ${audio.uri}');
    await _showOpenFailure(ref);
    return;
  }
  final track =
      await _findLibraryTrack(ref, path) ?? await _openedTrack(ref, path);
  if (track == null) {
    await _showOpenFailure(ref);
    return;
  }
  await ref.read(playerProvider.notifier).loadQueueAndPlay([track], 0);
}

/// Stored track for the local file at [path], when the library has it.
Future<Track?> _findLibraryTrack(Ref ref, String path) async {
  final tracks = await ref.read(trackLookupProvider).tracksByIds([
    '${LocalMusicSource.sourceId}:$path',
  ]);
  return tracks.isEmpty ? null : tracks.first;
}

/// Track read straight from the tags of a file outside the library.
///
/// Nothing is stored: the opened track only lives in the player queue.
Future<Track?> _openedTrack(Ref ref, String path) async {
  try {
    final tags = await ref.read(localAudioFilesProvider).readTags([path]);
    if (tags.isEmpty) return null;
    return openedTrackFromTags(tags.first);
  } on Object catch (error, stackTrace) {
    Logger.error(
      'Could not read the tags of the opened audio file',
      error: error,
      stackTrace: stackTrace,
    );
    return null;
  }
}

Future<void> _showOpenFailure(Ref ref) async {
  final code = ref.read(settingsProvider).localeCode;
  final locale = code == null
      ? WidgetsBinding.instance.platformDispatcher.locale
      : Locale(code);
  const supported = AppLocalizations.supportedLocales;
  final resolved =
      supported.any(
        (candidate) => candidate.languageCode == locale.languageCode,
      )
      ? Locale(locale.languageCode)
      : supported.first;
  final l10n = lookupAppLocalizations(resolved);
  await AppToast.fromPresenter(ref.read(toastPresenterProvider))
      .show(l10n.openAudioFailed);
}

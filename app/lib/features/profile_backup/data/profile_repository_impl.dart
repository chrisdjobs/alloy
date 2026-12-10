import 'dart:async';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/platform/app_icon_switcher.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/library_repository.dart';
import 'package:alloy/features/library/domain/lyrics_archive.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:alloy/features/playlists/domain/playlist_repository.dart';
import 'package:alloy/features/profile_backup/domain/profile_repository.dart';
import 'package:alloy/features/profile_backup/domain/user_profile.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/domain/settings_repository.dart';

/// [ProfileRepository] that reads and writes the local feature repositories.
///
/// No audio or file ever travels: lists carry light track references, and the
/// importer resolves them against the library of this device.
final class ProfileRepositoryImpl implements ProfileRepository {
  /// Creates the repository around the feature repositories.
  new({
    required this.settings,
    required this.playlists,
    required this.library,
    this.appIcons,
  });

  /// Persisted visual and behavioural preferences.
  final SettingsRepository settings;

  /// Custom lists and the favorite flag.
  final PlaylistRepository playlists;

  /// Library tracks and the listening history.
  final LibraryRepository library;

  /// Applies the imported launcher icon to the host, when there is one.
  final AppIconSwitcher? appIcons;

  @override
  Future<Result<UserProfile>> exportProfile() async {
    try {
      final lists = await playlists.playlistsStream().first;
      final exportedPlaylists = <ProfilePlaylist>[];
      for (final playlist in lists) {
        if (playlist.kind != PlaylistKind.custom) continue;
        final tracks = await playlists.tracksStream(playlist.id).first;
        exportedPlaylists.add(
          ProfilePlaylist(
            name: playlist.name,
            tracks: tracks.map(_toRef).toList(growable: false),
          ),
        );
      }

      final favoriteIds = await playlists.favoriteTrackIdsStream().first;
      final favoriteTracks = await library.tracksByIds(
        favoriteIds.toList(growable: false),
      );

      final history = await library.playHistory();
      final statisticsIds = {for (final record in history) record.trackId};
      final statisticsTracks = await library.tracksByIds(
        statisticsIds.toList(growable: false),
      );

      final storedLyrics = await library.storedLyrics();
      final lyricsById = {
        for (final entry in storedLyrics) entry.trackId: entry,
      };
      final lyricsTracks = await library.tracksByIds(
        lyricsById.keys.toList(growable: false),
      );
      final exportedLyrics = [
        for (final track in lyricsTracks)
          if (lyricsById[track.id] case final entry?)
            ProfileLyrics(
              track: _toRef(track),
              text: entry.text,
              translations: [
                for (final translation in entry.translations)
                  ProfileLyricsTranslation(
                    language: translation.language,
                    lyricsHash: translation.lyricsHash,
                    lines: translation.lines,
                  ),
              ],
            ),
      ];

      return Ok(
        UserProfile(
          exportedAt: DateTime.now(),
          settings: settings.current,
          playlists: exportedPlaylists,
          favorites: favoriteTracks.map(_toRef).toList(growable: false),
          statistics: ProfileStatistics(
            tracks: statisticsTracks.map(_toRef).toList(growable: false),
            plays: [
              for (final record in history)
                ProfilePlay(trackId: record.trackId, playedAt: record.playedAt),
            ],
          ),
          lyrics: exportedLyrics,
        ),
      );
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not read the profile',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<ProfileImportReport>> importProfile(
    UserProfile profile, {
    required ProfileImportSelection selection,
  }) async {
    try {
      final settingsFailure = await _importSettings(
        profile.settings,
        applySettings: selection.settings,
        applyExcludedFolders: selection.excludedFolders,
      );
      if (settingsFailure != null) return Err(settingsFailure);

      final report = _ReportBuilder();
      final needsTracks =
          selection.playlists ||
          selection.favorites ||
          selection.statistics ||
          selection.lyrics;
      if (needsTracks) {
        final resolver = _TrackResolver(await library.tracksStream().first);
        if (selection.favorites) {
          final failure = await _importFavorites(
            profile.favorites,
            resolver,
            report,
          );
          if (failure != null) return Err(failure);
        }
        if (selection.playlists) {
          final failure = await _importPlaylists(
            profile.playlists,
            resolver,
            report,
          );
          if (failure != null) return Err(failure);
        }
        if (selection.statistics) {
          final failure = await _importStatistics(
            profile.statistics,
            resolver,
            report,
          );
          if (failure != null) return Err(failure);
        }
        if (selection.lyrics) {
          final failure = await _importLyrics(profile.lyrics, resolver, report);
          if (failure != null) return Err(failure);
        }
      }
      return Ok(report.build());
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not import the profile',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Merges the imported preferences, keeping the local onboarding flag.
  Future<Failure?> _importSettings(
    AppSettings imported, {
    required bool applySettings,
    required bool applyExcludedFolders,
  }) async {
    if (!applySettings && !applyExcludedFolders) return null;
    final current = settings.current;
    final merged = applySettings
        ? imported.copyWith(
            // Reaching the settings means the first run is done here; an
            // import must never send the app back to the onboarding.
            onboardingCompleted: current.onboardingCompleted,
            excludedFolders: applyExcludedFolders
                ? imported.excludedFolders
                : current.excludedFolders,
          )
        : current.copyWith(excludedFolders: imported.excludedFolders);
    final failure = (await settings.save(merged)).failureOrNull;
    // The launcher icon lives on the host instead of the settings rows, so the
    // imported choice is applied here as the settings screen would.
    if (failure == null &&
        applySettings &&
        merged.appIconId != current.appIconId) {
      await appIcons?.setIcon(merged.appIconId);
    }
    return failure;
  }

  Future<Failure?> _importFavorites(
    List<ProfileTrackRef> refs,
    _TrackResolver resolver,
    _ReportBuilder report,
  ) async {
    final current = await playlists.favoriteTrackIdsStream().first;
    for (final ref in refs) {
      final id = resolver.resolve(ref);
      if (id == null) {
        report.missingTracks++;
        continue;
      }
      report.favorites++;
      if (current.contains(id)) continue;
      final failure = (await playlists.toggleFavorite(id)).failureOrNull;
      if (failure != null) return failure;
    }
    return null;
  }

  Future<Failure?> _importPlaylists(
    List<ProfilePlaylist> imported,
    _TrackResolver resolver,
    _ReportBuilder report,
  ) async {
    final existing = {
      for (final playlist in await playlists.playlistsStream().first)
        if (playlist.kind == PlaylistKind.custom)
          _nameKey(playlist.name): playlist.id,
    };
    for (final entry in imported) {
      var playlistId = existing[_nameKey(entry.name)];
      if (playlistId == null) {
        final created = await playlists.createPlaylist(entry.name);
        final failure = created.failureOrNull;
        if (failure != null) return failure;
        playlistId = created.valueOrNull!.id;
        existing[_nameKey(entry.name)] = playlistId;
      }
      report.playlists++;
      for (final ref in entry.tracks) {
        final id = resolver.resolve(ref);
        if (id == null) {
          report.missingTracks++;
          continue;
        }
        final failure = (await playlists.setMembership(
          playlistId,
          id,
          member: true,
        )).failureOrNull;
        if (failure != null) return failure;
        report.tracks++;
      }
    }
    return null;
  }

  Future<Failure?> _importStatistics(
    ProfileStatistics statistics,
    _TrackResolver resolver,
    _ReportBuilder report,
  ) async {
    final localIds = <String, String>{};
    for (final ref in statistics.tracks) {
      final id = resolver.resolve(ref);
      if (id == null) {
        report.missingTracks++;
        continue;
      }
      localIds[ref.id] = id;
    }
    final records = <PlayRecord>[
      for (final play in statistics.plays)
        if (localIds[play.trackId] case final id?)
          PlayRecord(trackId: id, playedAt: play.playedAt),
    ];
    final restored = await library.restorePlayHistory(records);
    final failure = restored.failureOrNull;
    if (failure != null) return failure;
    report.plays = restored.valueOrNull ?? 0;
    return null;
  }

  Future<Failure?> _importLyrics(
    List<ProfileLyrics> imported,
    _TrackResolver resolver,
    _ReportBuilder report,
  ) async {
    final entries = <StoredLyrics>[];
    for (final item in imported) {
      final id = resolver.resolve(item.track);
      if (id == null) {
        report.missingTracks++;
        continue;
      }
      entries.add(
        StoredLyrics(
          trackId: id,
          text: item.text,
          translations: [
            for (final translation in item.translations)
              StoredLyricsTranslation(
                language: translation.language,
                lyricsHash: translation.lyricsHash,
                lines: translation.lines,
              ),
          ],
        ),
      );
    }
    if (entries.isEmpty) return null;
    final restored = await library.restoreLyrics(entries);
    final failure = restored.failureOrNull;
    if (failure != null) return failure;
    final value = restored.valueOrNull;
    report
      ..lyrics = value?.lyrics ?? 0
      ..translations = value?.translations ?? 0;
    return null;
  }

  ProfileTrackRef _toRef(Track track) {
    return ProfileTrackRef(
      id: track.id,
      title: track.title,
      artist: track.artist,
      album: track.album,
      durationMs: track.durationMs,
    );
  }
}

/// Accumulates the figures of one import.
final class _ReportBuilder {
  int playlists = 0;
  int tracks = 0;
  int favorites = 0;
  int plays = 0;
  int lyrics = 0;
  int translations = 0;
  int missingTracks = 0;

  ProfileImportReport build() => ProfileImportReport(
    playlists: playlists,
    tracks: tracks,
    favorites: favorites,
    plays: plays,
    lyrics: lyrics,
    translations: translations,
    missingTracks: missingTracks,
  );
}

/// Finds the local id of an imported track reference.
///
/// The exact id is tried first. Because local ids carry an absolute file path,
/// it usually fails after moving to another device; the metadata fingerprint
/// and then the title/artist pair are the fallbacks. A fallback only wins when
/// exactly one local track matches, so duplicates are never guessed.
final class _TrackResolver {
  new(List<Track> tracks)
    : _byId = {for (final track in tracks) track.id: track},
      _byFingerprint = _uniqueBy(tracks, _fingerprint),
      _byTitleArtist = _uniqueBy(tracks, _titleArtistKey);

  final Map<String, Track> _byId;
  final Map<String, Track> _byFingerprint;
  final Map<String, Track> _byTitleArtist;

  String? resolve(ProfileTrackRef ref) {
    final byId = _byId[ref.id];
    if (byId != null) return byId.id;
    final byFingerprint =
        _byFingerprint[_fingerprintOf(
          ref.title,
          ref.artist,
          ref.album,
          ref.durationMs,
        )];
    if (byFingerprint != null) return byFingerprint.id;
    return _byTitleArtist[_titleArtistOf(ref.title, ref.artist)]?.id;
  }
}

String _nameKey(String name) => name.trim().toLowerCase();

String _fingerprint(Track track) =>
    _fingerprintOf(track.title, track.artist, track.album, track.durationMs);

String _fingerprintOf(
  String title,
  String? artist,
  String? album,
  int? durationMs,
) =>
    '${_normalize(title)}|${_normalize(artist)}|${_normalize(album)}|'
    '${durationMs ?? ''}';

String _titleArtistKey(Track track) =>
    _titleArtistOf(track.title, track.artist);

String _titleArtistOf(String title, String? artist) =>
    '${_normalize(title)}|${_normalize(artist)}';

String _normalize(String? value) {
  if (value == null) return '';
  return value.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Keeps only the keys that belong to one track, so a tie is not resolved.
Map<String, Track> _uniqueBy(List<Track> tracks, String Function(Track) key) {
  final grouped = <String, List<Track>>{};
  for (final track in tracks) {
    grouped.putIfAbsent(key(track), () => []).add(track);
  }
  return {
    for (final entry in grouped.entries)
      if (entry.value.length == 1) entry.key: entry.value.single,
  };
}

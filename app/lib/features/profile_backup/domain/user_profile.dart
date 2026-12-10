import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_profile.freezed.dart';

/// Version of the file format this build writes.
///
/// A newer file is rejected on import instead of being half understood.
const int userProfileVersion = 1;

/// A track of a list, stored as a light reference.
///
/// The id is local to the device that exported it (a local file is keyed by
/// its absolute path), so the importer also uses [title], [artist], [album]
/// and [durationMs] to find the same song again after a rescan on another
/// device. Audio, files and tags are never part of the profile.
@freezed
abstract class ProfileTrackRef with _$ProfileTrackRef {
  /// Creates a track reference.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory ProfileTrackRef({
    required String id,
    required String title,
    String? artist,
    String? album,
    int? durationMs,
  }) = _ProfileTrackRef;
}

/// One custom playlist and its tracks, in order.
@freezed
abstract class ProfilePlaylist with _$ProfilePlaylist {
  /// Creates a playlist entry.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory ProfilePlaylist({
    required String name,
    required List<ProfileTrackRef> tracks,
  }) = _ProfilePlaylist;
}

/// One counted play of the listening history.
@freezed
abstract class ProfilePlay with _$ProfilePlay {
  /// Creates a play entry.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory ProfilePlay({
    required String trackId,
    required DateTime playedAt,
  }) = _ProfilePlay;
}

/// Listening history carried by the profile.
///
/// The plays point at [tracks] by id; the importer resolves them to the local
/// library before writing anything, so plays of songs that are not on the new
/// device are simply left out.
@freezed
abstract class ProfileStatistics with _$ProfileStatistics {
  /// Creates the statistics section.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory ProfileStatistics({
    @Default(<ProfileTrackRef>[]) List<ProfileTrackRef> tracks,
    @Default(<ProfilePlay>[]) List<ProfilePlay> plays,
  }) = _ProfileStatistics;
}

/// Everything the listener can move to another device.
@freezed
abstract class UserProfile with _$UserProfile {
  /// Creates a profile file.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory UserProfile({
    required DateTime exportedAt,
    required AppSettings settings,
    @Default(userProfileVersion) int version,
    @Default(<ProfilePlaylist>[]) List<ProfilePlaylist> playlists,
    @Default(<ProfileTrackRef>[]) List<ProfileTrackRef> favorites,
    @Default(ProfileStatistics()) ProfileStatistics statistics,
  }) = _UserProfile;
}

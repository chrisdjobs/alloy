import 'package:alloy/core/result.dart';
import 'package:alloy/features/profile_backup/domain/user_profile.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'profile_repository.freezed.dart';

/// Categories the listener can choose when importing a profile.
@freezed
abstract class ProfileImportSelection with _$ProfileImportSelection {
  /// Creates a selection; every category starts included.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory ProfileImportSelection({
    @Default(true) bool settings,
    @Default(true) bool excludedFolders,
    @Default(true) bool playlists,
    @Default(true) bool favorites,
    @Default(true) bool statistics,
    @Default(true) bool lyrics,
  }) = _ProfileImportSelection;
}

/// What an import brought over.
///
/// [missingTracks] counts the references that were not found in the local
/// library; they are reported, never treated as an error.
@freezed
abstract class ProfileImportReport with _$ProfileImportReport {
  /// Creates an import report.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory ProfileImportReport({
    @Default(0) int playlists,
    @Default(0) int tracks,
    @Default(0) int favorites,
    @Default(0) int plays,
    @Default(0) int lyrics,
    @Default(0) int translations,
    @Default(0) int missingTracks,
  }) = _ProfileImportReport;
}

/// Reads and applies [UserProfile]s against the local data.
abstract interface class ProfileRepository {
  /// Collects the current settings, lists, favorites and play history.
  Future<Result<UserProfile>> exportProfile();

  /// Applies the categories marked in [selection] from [profile].
  ///
  /// Categories that were not selected keep the values already on the device.
  Future<Result<ProfileImportReport>> importProfile(
    UserProfile profile, {
    required ProfileImportSelection selection,
  });
}

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/profile_backup/domain/profile_codec.dart';
import 'package:alloy/features/profile_backup/domain/profile_file_gateway.dart';
import 'package:alloy/features/profile_backup/domain/profile_repository.dart';
import 'package:alloy/features/profile_backup/domain/user_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_backup_notifier.g.dart';

/// Repository behind the profile backup; bootstrap overrides it.
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  throw UnimplementedError(
    'profileRepositoryProvider must be overridden during bootstrap',
  );
});

/// Picks and saves the profile file; bootstrap overrides it.
final profileFileGatewayProvider = Provider<ProfileFileGateway>((ref) {
  throw UnimplementedError(
    'profileFileGatewayProvider must be overridden during bootstrap',
  );
});

/// Exports and imports the listener profile.
///
/// The screens keep only their own busy flag; every operation reports its
/// outcome as a [Result] so errors stay out of the widgets.
@Riverpod(keepAlive: true)
class ProfileBackupNotifier extends _$ProfileBackupNotifier {
  @override
  void build() {}

  /// Exports the profile and saves it as a JSON file.
  ///
  /// Completes with the folder the file landed in.
  Future<Result<String>> exportProfile() async {
    final exported = await ref.read(profileRepositoryProvider).exportProfile();
    final profile = exported.valueOrNull;
    final readFailure = exported.failureOrNull;
    if (readFailure != null) return Err(readFailure);
    try {
      final path = await ref
          .read(profileFileGatewayProvider)
          .saveProfileFile(
            name: ProfileCodec.fileName(DateTime.now()),
            bytes: ProfileCodec.encode(profile!),
          );
      return Ok(path);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not save the profile file',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Opens the picker and decodes the chosen file.
  ///
  /// Completes with null when the listener cancels the picker.
  Future<Result<UserProfile?>> pickProfile() async {
    try {
      final bytes = await ref
          .read(profileFileGatewayProvider)
          .pickProfileFile();
      if (bytes == null) return const Ok<UserProfile?>(null);
      return switch (ProfileCodec.decode(bytes)) {
        Ok(:final value) => Ok<UserProfile?>(value),
        Err(:final failure) => Err<UserProfile?>(failure),
      };
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not read the profile file',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Applies the categories marked in [selection] from [profile].
  Future<Result<ProfileImportReport>> importProfile(
    UserProfile profile, {
    required ProfileImportSelection selection,
  }) {
    return ref
        .read(profileRepositoryProvider)
        .importProfile(profile, selection: selection);
  }
}

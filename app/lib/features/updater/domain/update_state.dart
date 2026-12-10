import 'package:freezed_annotation/freezed_annotation.dart';

part 'update_state.freezed.dart';

/// What the updater remembers between launches.
@freezed
abstract class UpdateState with _$UpdateState {
  /// Creates the state; every field is empty until the first check.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory UpdateState({
    /// When the last automatic check ran, in UTC.
    DateTime? lastCheckedAt,

    /// Base version code the listener postponed, so it is not offered again
    /// by the automatic check of this release.
    int? postponedVersion,
  }) = _UpdateState;
}

/// Persists [UpdateState] between app launches.
abstract interface class UpdateStateStore {
  /// Reads the stored state; defaults when there is nothing usable yet.
  Future<UpdateState> read();

  /// Replaces the stored state.
  Future<void> write(UpdateState state);
}

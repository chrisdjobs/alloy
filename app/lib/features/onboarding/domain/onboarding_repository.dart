/// Reads and writes whether the first-run onboarding was completed.
///
/// The flag lives with the rest of the persisted settings when the host has
/// storage; [InMemoryOnboardingRepository] keeps widgets and tests working
/// without one.
abstract interface class OnboardingRepository {
  /// Whether the onboarding was completed in a previous run.
  bool get isCompleted;

  /// Persists that the onboarding is done.
  Future<void> markCompleted();
}

/// [OnboardingRepository] that keeps the flag in memory.
final class InMemoryOnboardingRepository implements OnboardingRepository {
  /// Creates the repository, optionally already completed.
  new({bool initiallyCompleted = false}) : _completed = initiallyCompleted;

  bool _completed;

  @override
  bool get isCompleted => _completed;

  @override
  Future<void> markCompleted() async => _completed = true;
}

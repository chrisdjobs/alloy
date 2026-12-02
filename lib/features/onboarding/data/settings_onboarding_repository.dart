import 'package:alloy/core/logger.dart';
import 'package:alloy/features/onboarding/domain/onboarding_repository.dart';
import 'package:alloy/features/settings/domain/settings_repository.dart';

/// [OnboardingRepository] backed by the persisted app settings.
final class SettingsOnboardingRepository implements OnboardingRepository {
  /// Creates the repository around [settings].
  const new({required this.settings});

  /// Persisted settings that hold the flag.
  final SettingsRepository settings;

  @override
  bool get isCompleted => settings.current.onboardingCompleted;

  @override
  Future<void> markCompleted() async {
    final failure = (await settings.save(
      settings.current.copyWith(onboardingCompleted: true),
    )).failureOrNull;
    if (failure == null) return;
    // A failed write does not block the app: the onboarding shows once more
    // on the next launch, which is the same state the user was already in.
    Logger.error(
      failure.message ?? 'Could not mark the onboarding as completed',
      error: failure.cause,
      stackTrace: failure.stackTrace,
    );
  }
}

import 'package:alloy/features/onboarding/domain/onboarding_repository.dart';
import 'package:alloy/features/onboarding/domain/onboarding_step.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'onboarding_notifier.g.dart';

/// Repository behind the onboarding.
///
/// Bootstrap overrides it with the one backed by the persisted settings; the
/// in-memory fallback keeps widgets and tests working without storage.
final onboardingRepositoryProvider = Provider<OnboardingRepository>((ref) {
  return InMemoryOnboardingRepository();
});

/// Walk through the onboarding screens and remembers when it is done.
@Riverpod(keepAlive: true)
class OnboardingNotifier extends _$OnboardingNotifier {
  @override
  OnboardingStep build() => OnboardingStep.welcome;

  /// Moves to the next screen; on the last one the state stays put.
  void next() {
    final index = OnboardingStep.values.indexOf(state);
    if (index >= OnboardingStep.values.length - 1) return;
    state = OnboardingStep.values[index + 1];
  }

  /// Persists that the onboarding is done.
  ///
  /// The screen leaves for Home afterwards. A failed write only means the
  /// onboarding shows once more on the next launch.
  Future<void> complete() async {
    await ref.read(onboardingRepositoryProvider).markCompleted();
  }
}

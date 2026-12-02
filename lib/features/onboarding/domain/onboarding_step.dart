/// Screens of the first-run onboarding, in the order they are shown.
enum OnboardingStep {
  /// Introduction to the app and what it promises.
  welcome,

  /// Gestures and features worth knowing before the first song.
  tips,

  /// Optional accent color selection.
  appearance,

  /// Notification permission for the media controls.
  notifications,

  /// Music folder and read-audio permission.
  music,

  /// Closing screen that hands the app over.
  done,
}

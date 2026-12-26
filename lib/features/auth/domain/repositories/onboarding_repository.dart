/// Contract for persisting onboarding completion state locally.
abstract interface class OnboardingRepository {
  bool isOnboardingCompleted();
  Future<void> setOnboardingCompleted(bool completed);
}

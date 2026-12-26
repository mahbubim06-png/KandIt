import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/onboarding_repository.dart';

/// Persists onboarding completion using [SharedPreferences].
class OnboardingRepositoryImpl implements OnboardingRepository {
  const OnboardingRepositoryImpl(this._preferences);

  static const String onboardingCompletedKey = 'kandit_onboarding_completed';

  final SharedPreferences _preferences;

  @override
  bool isOnboardingCompleted() {
    return _preferences.getBool(onboardingCompletedKey) ?? false;
  }

  @override
  Future<void> setOnboardingCompleted(bool completed) {
    return _preferences.setBool(onboardingCompletedKey, completed);
  }
}

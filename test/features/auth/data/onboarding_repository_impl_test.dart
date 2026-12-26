import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/features/auth/data/repositories/onboarding_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('OnboardingRepositoryImpl', () {
    test('defaults to false and persists completion state', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = OnboardingRepositoryImpl(prefs);

      expect(repo.isOnboardingCompleted(), isFalse);

      await repo.setOnboardingCompleted(true);
      expect(repo.isOnboardingCompleted(), isTrue);
      expect(
        prefs.getBool(OnboardingRepositoryImpl.onboardingCompletedKey),
        isTrue,
      );
    });
  });
}

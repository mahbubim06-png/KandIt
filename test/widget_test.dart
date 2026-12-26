import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/app/app.dart';
import 'package:kandit/core/shared/widgets/kandit_logo.dart';
import 'package:kandit/features/auth/presentation/onboarding_screen.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';

import 'helpers/fake_auth_repositories.dart';

void main() {
  testWidgets(
    'Splash screen shows KandIt branding then navigates to Onboarding',
    (tester) async {
      final authRepo = FakeAuthRepository();
      final onboardingRepo = FakeOnboardingRepository(completed: false);
      addTearDown(authRepo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            onboardingRepositoryProvider.overrideWithValue(onboardingRepo),
          ],
          child: const KanditApp(),
        ),
      );
      await tester.pump();

      expect(find.byType(KanditLogo), findsOneWidget);
      expect(find.text('KandIt', findRichText: true), findsOneWidget);
      expect(find.text('Find  •  Report  •  Reconnect'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);
    },
  );
}

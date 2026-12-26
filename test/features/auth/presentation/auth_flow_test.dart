import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/app/app.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/features/auth/domain/entities/app_user.dart';
import 'package:kandit/features/auth/presentation/forgot_password_screen.dart';
import 'package:kandit/features/auth/presentation/login_screen.dart';
import 'package:kandit/features/auth/presentation/onboarding_screen.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/auth/presentation/signup_screen.dart';
import 'package:kandit/features/home/presentation/home_screen.dart';
import 'package:kandit/features/home/presentation/providers/home_providers.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/support/presentation/providers/support_providers.dart';

import '../../../helpers/fake_auth_repositories.dart';
import '../../../helpers/fake_home_repository.dart';
import '../../../helpers/fake_items_repository.dart';
import '../../../helpers/fake_support_repository.dart';

void main() {
  Future<void> pumpApp(
    WidgetTester tester, {
    required FakeAuthRepository authRepo,
    required FakeOnboardingRepository onboardingRepo,
  }) async {
    final homeRepo = FakeHomeRepository();
    final itemsRepo = FakeItemsRepository();
    final supportRepo = FakeSupportRepository();
    addTearDown(homeRepo.dispose);
    addTearDown(itemsRepo.dispose);
    addTearDown(supportRepo.dispose);

    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          onboardingRepositoryProvider.overrideWithValue(onboardingRepo),
          homeRepositoryProvider.overrideWithValue(homeRepo),
          itemsRepositoryProvider.overrideWithValue(itemsRepo),
          supportRepositoryProvider.overrideWithValue(supportRepo),
        ],
        child: const KanditApp(),
      ),
    );
    await tester.pump();
  }

  group('Phase 2 Auth Navigation & Flows', () {
    testWidgets('Splash navigates to Login when onboarding already completed', (
      tester,
    ) async {
      final authRepo = FakeAuthRepository();
      final onboardingRepo = FakeOnboardingRepository(completed: true);
      addTearDown(authRepo.dispose);

      await pumpApp(tester, authRepo: authRepo, onboardingRepo: onboardingRepo);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('Splash navigates straight to Home when user is signed in', (
      tester,
    ) async {
      final authRepo = FakeAuthRepository(
        initialUser: const AppUser(
          uid: 'u1',
          email: 'signedin@kandit.app',
          displayName: 'Sam Lee',
        ),
      );
      final onboardingRepo = FakeOnboardingRepository(completed: true);
      addTearDown(authRepo.dispose);

      await pumpApp(tester, authRepo: authRepo, onboardingRepo: onboardingRepo);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Hi, Sam'), findsOneWidget);
    });

    testWidgets('Onboarding Skip saves completion and navigates to Login', (
      tester,
    ) async {
      final authRepo = FakeAuthRepository();
      final onboardingRepo = FakeOnboardingRepository(completed: false);
      addTearDown(authRepo.dispose);

      await pumpApp(tester, authRepo: authRepo, onboardingRepo: onboardingRepo);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(onboardingRepo.isOnboardingCompleted(), isTrue);
      expect(onboardingRepo.setCalls, 1);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets(
      'Onboarding paginates through slides and Get Started completes flow',
      (tester) async {
        final authRepo = FakeAuthRepository();
        final onboardingRepo = FakeOnboardingRepository(completed: false);
        addTearDown(authRepo.dispose);

        await pumpApp(
          tester,
          authRepo: authRepo,
          onboardingRepo: onboardingRepo,
        );
        await tester.pump(const Duration(milliseconds: 2500));
        await tester.pumpAndSettle();

        expect(find.text('Spot & Report in Seconds'), findsOneWidget);
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('Stay Updated Automatically'), findsOneWidget);
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('Verified, Safe Reconnections'), findsOneWidget);
        await tester.tap(find.text('Get Started'));
        await tester.pumpAndSettle();

        expect(onboardingRepo.isOnboardingCompleted(), isTrue);
        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Login validates fields, shows AuthFailure error, then signs in and signs out',
      (tester) async {
        final authRepo = FakeAuthRepository(
          nextFailure: const AuthFailure('Incorrect email or password.'),
        );
        final onboardingRepo = FakeOnboardingRepository(completed: true);
        addTearDown(authRepo.dispose);

        await pumpApp(
          tester,
          authRepo: authRepo,
          onboardingRepo: onboardingRepo,
        );
        await tester.pump(const Duration(milliseconds: 2500));
        await tester.pumpAndSettle();

        // Trigger validation errors with empty submit
        await tester.tap(find.text('Sign In'));
        await tester.pump();
        expect(find.text('Email address is required.'), findsOneWidget);
        expect(find.text('Password is required.'), findsOneWidget);

        // Submit valid format -> surface AuthFailure banner
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'user@kandit.app');
        await tester.enterText(fields.at(1), 'wrongpass');
        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();

        expect(find.text('Incorrect email or password.'), findsOneWidget);

        // Clear failure and sign in cleanly
        authRepo.nextFailure = null;
        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(authRepo.lastSignInEmail, 'user@kandit.app');

        // Navigate to Profile tab and log out with confirmation to return to Login
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        final logoutButton = find.text('Log out');
        await tester.ensureVisible(logoutButton);
        await tester.pumpAndSettle();
        await tester.tap(logoutButton);
        await tester.pumpAndSettle();
        expect(find.text('Log out of KandIt?'), findsOneWidget);
        await tester.tap(find.text('Log out').last);
        await tester.pumpAndSettle();

        expect(authRepo.signOutCount, 1);
        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );

    testWidgets('Signup validates inputs and creates account into Home', (
      tester,
    ) async {
      final authRepo = FakeAuthRepository();
      final onboardingRepo = FakeOnboardingRepository(completed: true);
      addTearDown(authRepo.dispose);

      await pumpApp(tester, authRepo: authRepo, onboardingRepo: onboardingRepo);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();
      expect(find.byType(SignupScreen), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Alex Rivera');
      await tester.enterText(fields.at(1), 'alex@kandit.app');
      await tester.enterText(fields.at(2), '+1 555 234 5678');
      await tester.enterText(fields.at(3), 'password123');
      await tester.enterText(fields.at(4), 'mismatch123');

      await tester.pumpAndSettle();
      final submitButton = find.widgetWithText(KanditButton, 'Create Account');
      await tester.ensureVisible(submitButton);
      await tester.pumpAndSettle();
      await tester.tap(submitButton);
      await tester.pumpAndSettle();
      expect(find.text('Passwords do not match.'), findsOneWidget);

      await tester.enterText(fields.at(4), 'password123');
      await tester.pumpAndSettle();
      await tester.ensureVisible(submitButton);
      await tester.pumpAndSettle();
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(authRepo.lastSignUpFullName, 'Alex Rivera');
      expect(authRepo.lastSignUpEmail, 'alex@kandit.app');
      expect(authRepo.lastSignUpPhone, '+1 555 234 5678');
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('Forgot Password validates email and displays success banner', (
      tester,
    ) async {
      final authRepo = FakeAuthRepository();
      final onboardingRepo = FakeOnboardingRepository(completed: true);
      addTearDown(authRepo.dispose);

      await pumpApp(tester, authRepo: authRepo, onboardingRepo: onboardingRepo);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(find.byType(ForgotPasswordScreen), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'reset@kandit.app');
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();

      expect(authRepo.lastResetEmail, 'reset@kandit.app');
      expect(find.text('Reset email sent'), findsOneWidget);
    });

    testWidgets('Google Sign-In on LoginScreen signs in and navigates to Home',
        (tester) async {
      final authRepo = FakeAuthRepository();
      final onboardingRepo = FakeOnboardingRepository(completed: true);
      addTearDown(authRepo.dispose);

      await pumpApp(tester, authRepo: authRepo, onboardingRepo: onboardingRepo);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      final googleButton = find.text('Continue with Google');
      expect(googleButton, findsOneWidget);
      await tester.ensureVisible(googleButton);
      await tester.pumpAndSettle();
      await tester.tap(googleButton);
      await tester.pumpAndSettle();

      expect(authRepo.googleSignInCount, 1);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Hi, Taylor'), findsOneWidget);
    });

    testWidgets(
      'Google Sign-In cancellation stays on LoginScreen without error banner',
      (tester) async {
        final authRepo = FakeAuthRepository(
          nextFailure: const AuthCancelledFailure('Google sign-in was cancelled.'),
        );
        final onboardingRepo = FakeOnboardingRepository(completed: true);
        addTearDown(authRepo.dispose);

        await pumpApp(
          tester,
          authRepo: authRepo,
          onboardingRepo: onboardingRepo,
        );
        await tester.pump(const Duration(milliseconds: 2500));
        await tester.pumpAndSettle();

        final googleButton = find.text('Continue with Google');
        await tester.ensureVisible(googleButton);
        await tester.pumpAndSettle();
        await tester.tap(googleButton);
        await tester.pumpAndSettle();

        expect(authRepo.googleSignInCount, 1);
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.text('Google sign-in was cancelled.'), findsNothing);
      },
    );

    testWidgets(
      'Google Sign-In failure shows error banner on LoginScreen',
      (tester) async {
        final authRepo = FakeAuthRepository(
          nextFailure: const AuthFailure(
            'Google Sign-In is not configured properly. Please check your setup.',
          ),
        );
        final onboardingRepo = FakeOnboardingRepository(completed: true);
        addTearDown(authRepo.dispose);

        await pumpApp(
          tester,
          authRepo: authRepo,
          onboardingRepo: onboardingRepo,
        );
        await tester.pump(const Duration(milliseconds: 2500));
        await tester.pumpAndSettle();

        final googleButton = find.text('Continue with Google');
        await tester.ensureVisible(googleButton);
        await tester.pumpAndSettle();
        await tester.tap(googleButton);
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(
          find.text(
            'Google Sign-In is not configured properly. Please check your setup.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('Google Sign-In on SignupScreen signs in and navigates to Home',
        (tester) async {
      final authRepo = FakeAuthRepository();
      final onboardingRepo = FakeOnboardingRepository(completed: true);
      addTearDown(authRepo.dispose);

      await pumpApp(tester, authRepo: authRepo, onboardingRepo: onboardingRepo);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();
      expect(find.byType(SignupScreen), findsOneWidget);

      final googleButton = find.text('Continue with Google');
      await tester.ensureVisible(googleButton);
      await tester.pumpAndSettle();
      await tester.tap(googleButton);
      await tester.pumpAndSettle();

      expect(authRepo.googleSignInCount, 1);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });
}

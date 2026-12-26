import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kandit/features/assistant/presentation/assistant_screen.dart';
import 'package:kandit/features/auth/domain/entities/app_user.dart';
import 'package:kandit/features/auth/presentation/forgot_password_screen.dart';
import 'package:kandit/features/auth/presentation/login_screen.dart';
import 'package:kandit/features/auth/presentation/onboarding_screen.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/auth/presentation/signup_screen.dart';
import 'package:kandit/features/auth/presentation/splash_screen.dart';
import 'package:kandit/features/home/presentation/home_screen.dart';
import 'package:kandit/features/home/presentation/home_shell_screen.dart';
import 'package:kandit/features/items/presentation/item_details_screen.dart';
import 'package:kandit/features/items/presentation/nearby_items_screen.dart';
import 'package:kandit/features/matches/presentation/matches_screen.dart';
import 'package:kandit/features/notifications/presentation/notifications_screen.dart';
import 'package:kandit/features/profile/presentation/edit_profile_screen.dart';
import 'package:kandit/features/profile/presentation/profile_screen.dart';
import 'package:kandit/features/reports/presentation/location_picker_screen.dart';
import 'package:kandit/features/reports/presentation/my_reports_screen.dart';
import 'package:kandit/features/reports/presentation/report_screen.dart';
import 'package:kandit/features/search/presentation/search_screen.dart';
import 'package:kandit/features/support/presentation/help_feedback_screen.dart';
import 'package:kandit/features/support/presentation/privacy_policy_screen.dart';
import 'package:kandit/features/support/presentation/terms_screen.dart';

import 'app_routes.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();

  ref.listen<AsyncValue<AppUser?>>(authStateChangesProvider, (prev, next) {
    final prevUid = prev?.asData?.value?.uid;
    final nextUid = next.asData?.value?.uid;
    if (prevUid != nextUid || next.hasError) {
      refreshNotifier.notify();
    }
  });
  ref.listen(onboardingCompletedProvider, (_, _) => refreshNotifier.notify());
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (location == AppRoutes.splash) return null;

      final authAsync = ref.read(authStateChangesProvider);
      final user =
          authAsync.asData?.value ?? ref.read(authRepositoryProvider).currentUser;
      final isLoggedIn = user != null;
      final onboardingDone = ref.read(onboardingCompletedProvider);

      final isPublicAuthRoute = location == AppRoutes.onboarding ||
          location == AppRoutes.login ||
          location == AppRoutes.signup ||
          location == AppRoutes.forgotPassword;

      if (!isLoggedIn) {
        if (!onboardingDone && location != AppRoutes.onboarding) {
          return AppRoutes.onboarding;
        }
        if (onboardingDone && location == AppRoutes.onboarding) {
          return AppRoutes.login;
        }
        if (!isPublicAuthRoute) {
          return onboardingDone ? AppRoutes.login : AppRoutes.onboarding;
        }
        return null;
      }

      if (isPublicAuthRoute) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return HomeShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.search,
                builder: (context, state) => const SearchScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.report,
                builder: (context, state) => const ReportScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.matches,
                builder: (context, state) => const MatchesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.nearbyItems,
        builder: (context, state) => const NearbyItemsScreen(),
      ),
      GoRoute(
        path: AppRoutes.locationPicker,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is Map<String, Object?>) {
            return LocationPickerScreen(
              initialLatitude: extra['latitude'] as double?,
              initialLongitude: extra['longitude'] as double?,
              initialLabel: extra['label'] as String?,
            );
          }
          return const LocationPickerScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.assistant,
        builder: (context, state) {
          final extra = state.extra;
          return AssistantScreen(
            initialPrompt: extra is String ? extra : null,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.myReports,
        builder: (context, state) => const MyReportsScreen(),
      ),
      GoRoute(
        path: AppRoutes.helpFeedback,
        builder: (context, state) => const HelpFeedbackScreen(),
      ),
      GoRoute(
        path: AppRoutes.terms,
        builder: (context, state) => const TermsScreen(),
      ),
      GoRoute(
        path: AppRoutes.privacy,
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: AppRoutes.itemDetails,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return ItemDetailsScreen(itemId: id);
        },
      ),
    ],
  );
});

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/app/app.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/features/assistant/presentation/assistant_screen.dart';
import 'package:kandit/features/auth/domain/entities/app_user.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/home/domain/entities/home_feed.dart';
import 'package:kandit/features/home/presentation/home_screen.dart';
import 'package:kandit/features/home/presentation/providers/home_providers.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/presentation/item_details_screen.dart';
import 'package:kandit/core/services/location_service.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/items/presentation/providers/location_providers.dart';
import 'package:kandit/features/matches/presentation/matches_screen.dart';
import 'package:kandit/features/notifications/presentation/notifications_screen.dart';
import 'package:kandit/features/profile/presentation/edit_profile_screen.dart';
import 'package:kandit/features/profile/presentation/profile_screen.dart';
import 'package:kandit/features/reports/presentation/my_reports_screen.dart';
import 'package:kandit/features/reports/presentation/report_screen.dart';
import 'package:kandit/features/search/presentation/search_screen.dart';
import 'package:kandit/features/support/presentation/providers/support_providers.dart';

import '../../../helpers/fake_auth_repositories.dart';
import '../../../helpers/fake_home_repository.dart';
import '../../../helpers/fake_items_repository.dart';
import '../../../helpers/fake_location_service.dart';
import '../../../helpers/fake_support_repository.dart';

void main() {
  Future<void> pumpSignedInApp(
    WidgetTester tester, {
    required FakeHomeRepository homeRepo,
    FakeItemsRepository? itemsRepo,
    AppUser user = const AppUser(
      uid: 'u-alex',
      email: 'alex@example.com',
      displayName: 'Alex Morgan',
    ),
  }) async {
    final authRepo = FakeAuthRepository(initialUser: user);
    final onboardingRepo = FakeOnboardingRepository(completed: true);
    final resolvedItemsRepo = itemsRepo ?? FakeItemsRepository();
    final supportRepo = FakeSupportRepository();
    addTearDown(authRepo.dispose);
    addTearDown(supportRepo.dispose);
    if (itemsRepo == null) {
      addTearDown(resolvedItemsRepo.dispose);
    }

    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          onboardingRepositoryProvider.overrideWithValue(onboardingRepo),
          homeRepositoryProvider.overrideWithValue(homeRepo),
          itemsRepositoryProvider.overrideWithValue(resolvedItemsRepo),
          supportRepositoryProvider.overrideWithValue(supportRepo),
          locationServiceProvider.overrideWithValue(
            FakeLocationService(
              nextResult: const LocationFetchResult.denied(
                'Location permission was denied.',
              ),
            ),
          ),
        ],
        child: const KanditApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();
  }

  group('Phase 3 & Full Functional Flows', () {
    testWidgets('renders all Figma Home sections and 5 bottom nav items', (
      tester,
    ) async {
      final homeRepo = FakeHomeRepository();
      addTearDown(homeRepo.dispose);

      await pumpSignedInApp(tester, homeRepo: homeRepo);

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('KandIt'), findsOneWidget);
      expect(find.text('Hi, Alex'), findsOneWidget);
      expect(find.text('Every item has a way home'), findsOneWidget);
      expect(
        find.text('Search nearby reports or start your own.'),
        findsOneWidget,
      );
      expect(find.text('Search lost and found items'), findsOneWidget);
      expect(find.text('I lost something'), findsOneWidget);
      expect(find.text('I found something'), findsOneWidget);

      for (final category in ['Bags', 'Keys', 'Phones', 'IDs', 'More']) {
        expect(find.text(category), findsOneWidget);
      }

      expect(find.text('AI match: 92%'), findsOneWidget);
      expect(find.text('A backpack like yours was found'), findsOneWidget);

      expect(find.text('Recently found'), findsOneWidget);
      expect(find.text('Black backpack'), findsOneWidget);
      expect(find.text('Library · Today'), findsOneWidget);
      expect(find.text('Blue bottle'), findsOneWidget);
      expect(find.text('Gym · 2 days ago'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Ask KandIt Assistant'), 200);
      expect(find.text('Recently lost'), findsOneWidget);
      expect(find.text('Silver keys'), findsOneWidget);
      expect(find.text('Cafeteria'), findsOneWidget);
      expect(find.text('Laptop backpack'), findsOneWidget);
      expect(find.text('Lab 3'), findsOneWidget);
      expect(find.text('Ask KandIt Assistant'), findsOneWidget);
      expect(find.text('Get help finding your item'), findsOneWidget);

      for (final tab in ['Home', 'Search', 'Report', 'Matches', 'Profile']) {
        expect(find.text(tab), findsOneWidget);
      }
    });

    testWidgets('connects bottom navigation tabs cleanly', (tester) async {
      final homeRepo = FakeHomeRepository();
      addTearDown(homeRepo.dispose);

      await pumpSignedInApp(tester, homeRepo: homeRepo);

      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(find.text('Discover'), findsOneWidget);

      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      expect(find.byType(ReportScreen), findsOneWidget);
      expect(find.text('Report lost item'), findsOneWidget);

      await tester.tap(find.text('Matches'));
      await tester.pumpAndSettle();
      expect(find.byType(MatchesScreen), findsOneWidget);
      expect(find.text('Your matches'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('alex@example.com'), findsOneWidget);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('connects Home CTAs, categories, item details, and assistant', (
      tester,
    ) async {
      final homeRepo = FakeHomeRepository();
      addTearDown(homeRepo.dispose);

      await pumpSignedInApp(tester, homeRepo: homeRepo);

      // Notification bell -> Notifications
      await tester.tap(find.bySemanticsLabel('Notifications, 1 unread'));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      // "I found something" -> Report in Found mode
      await tester.tap(find.text('I found something'));
      await tester.pumpAndSettle();
      expect(find.byType(ReportScreen), findsOneWidget);
      expect(find.text('Report found item'), findsOneWidget);

      // Back to Home, tap Bags category -> Search filtered to Bags
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bags'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(find.text('Black backpack'), findsOneWidget);
      expect(find.text('Blue bottle'), findsNothing);

      // Back to Home, tap AI match card -> Matches
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AI match: 92%'));
      await tester.pumpAndSettle();
      expect(find.byType(MatchesScreen), findsOneWidget);

      // Back to Home, tap Photo Tile -> Item Details & submit real claim
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Black backpack'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Black backpack'));
      await tester.pumpAndSettle();
      expect(find.byType(ItemDetailsScreen), findsOneWidget);
      expect(find.text('Found'), findsOneWidget);

      await tester.tap(find.text('This is mine – claim it'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextFormField),
        ).first,
        'Has an orange basketball keychain on the zipper',
      );
      await tester.tap(find.text('Submit claim'));
      await tester.pumpAndSettle();
      expect(find.text('Claim pending'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
          .clearSnackBars();
      await tester.pumpAndSettle();

      // Scroll to Ask KandIt Assistant -> AssistantScreen
      await tester.scrollUntilVisible(find.text('Ask KandIt Assistant'), 200);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ask KandIt Assistant'));
      await tester.pumpAndSettle();
      expect(find.byType(AssistantScreen), findsOneWidget);
    });

    testWidgets('validates and submits real Report, then shows in My Reports', (
      tester,
    ) async {
      final homeRepo = FakeHomeRepository();
      final itemsRepo = FakeItemsRepository();
      addTearDown(homeRepo.dispose);
      addTearDown(itemsRepo.dispose);

      await pumpSignedInApp(tester, homeRepo: homeRepo, itemsRepo: itemsRepo);

      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();

      // Trigger validation when empty
      await tester.tap(find.text('Submit report'));
      await tester.pump();
      expect(find.text('Item name is required.'), findsOneWidget);

      // Fill valid report
      final reportScreen = find.byType(ReportScreen);
      final fields = find.descendant(
        of: reportScreen,
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.at(0), 'Blue leather wallet');
      final categoryDropdown = find.descendant(
        of: reportScreen,
        matching: find.byType(DropdownButtonFormField<ItemCategory>),
      );
      await tester.ensureVisible(categoryDropdown);
      await tester.tap(categoryDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bags').last);
      await tester.pumpAndSettle();

      await tester.enterText(fields.at(1), 'Student Union');
      await tester.enterText(fields.at(2), 'Navy wallet with campus transit pass');

      await tester.tap(find.text('Submit report'));
      await tester.pumpAndSettle();

      expect(find.byType(ItemDetailsScreen), findsOneWidget);
      expect(find.text('Blue leather wallet'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      // Dismiss any SnackBar so the Save changes bar is unobstructed
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
          .clearSnackBars();
      await tester.pumpAndSettle();

      // Navigate to Profile -> tap Profile card -> EditProfileScreen -> Save -> My reports
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Alex Morgan'));
      await tester.pumpAndSettle();

      final profileNameField = find
          .descendant(
            of: find.byType(EditProfileScreen),
            matching: find.byType(TextFormField),
          )
          .first;
      await tester.enterText(profileNameField, 'Alex R. Morgan');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Alex R. Morgan'), findsOneWidget);

      await tester.tap(find.text('My reports'));
      await tester.pumpAndSettle();
      expect(find.byType(MyReportsScreen), findsOneWidget);
      expect(find.text('Blue leather wallet'), findsOneWidget);
    });

    testWidgets('renders error state with retry and empty state cleanly', (
      tester,
    ) async {
      final controller = StreamController<HomeFeed>.broadcast();
      addTearDown(controller.close);
      final homeRepo = FakeHomeRepository(
        nextError: const NetworkFailure('Offline right now.'),
      );
      addTearDown(homeRepo.dispose);

      await pumpSignedInApp(tester, homeRepo: homeRepo);

      expect(find.text('Offline right now.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      homeRepo.nextError = null;
      homeRepo.emit(const HomeFeed());
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('No recent reports yet'), findsOneWidget);
      expect(find.text('Report an item'), findsOneWidget);
    });
  });
}

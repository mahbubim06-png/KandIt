import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/features/assistant/presentation/assistant_screen.dart';
import 'package:kandit/features/auth/domain/entities/app_user.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/items/domain/entities/app_notification.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/domain/repositories/items_repository.dart';
import 'package:kandit/features/items/presentation/item_details_screen.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/matches/presentation/matches_screen.dart';
import 'package:kandit/features/notifications/presentation/notifications_screen.dart';
import 'package:kandit/features/search/presentation/search_screen.dart';

import '../../../helpers/fake_auth_repositories.dart';
import '../../../helpers/fake_items_repository.dart';

void main() {
  Widget wrapWithScope({
    required Widget child,
    required FakeItemsRepository itemsRepo,
    AppUser user = const AppUser(
      uid: 'u-alex',
      email: 'alex@example.com',
      displayName: 'Alex Morgan',
    ),
  }) {
    final authRepo = FakeAuthRepository(initialUser: user);
    addTearDown(authRepo.dispose);
    return ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo),
        itemsRepositoryProvider.overrideWithValue(itemsRepo),
      ],
      child: MaterialApp(home: child),
    );
  }

  group('Real-world feature screens', () {
    testWidgets('SearchScreen filters live items by query and chips', (
      tester,
    ) async {
      final itemsRepo = FakeItemsRepository();
      addTearDown(itemsRepo.dispose);

      await tester.pumpWidget(
        wrapWithScope(child: const SearchScreen(), itemsRepo: itemsRepo),
      );
      await tester.pumpAndSettle();

      expect(find.text('Black backpack'), findsOneWidget);
      expect(find.text('Silver keys'), findsOneWidget);

      await tester.tap(find.text('Keys'));
      await tester.pumpAndSettle();
      expect(find.text('Silver keys'), findsOneWidget);
      expect(find.text('Black backpack'), findsNothing);

      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'bottle');
      await tester.pumpAndSettle();
      expect(find.text('Blue bottle'), findsOneWidget);
      expect(find.text('Silver keys'), findsNothing);
    });

    testWidgets('MatchesScreen computes real matches against user reports', (
      tester,
    ) async {
      final now = DateTime.now();
      final itemsRepo = FakeItemsRepository(
        initialItems: [
          LostFoundItem(
            id: 'lost-alex-bag',
            title: 'Black backpack',
            type: ItemReportType.lost,
            category: ItemCategory.bags,
            location: 'Library',
            description: 'Black canvas backpack',
            eventDate: now,
            status: ItemStatus.active,
            reporterId: 'u-alex',
            reporterName: 'Alex Morgan',
            createdAt: now,
            updatedAt: now,
          ),
          LostFoundItem(
            id: 'found-priya-bag',
            title: 'Black backpack',
            type: ItemReportType.found,
            category: ItemCategory.bags,
            location: 'Library',
            description: 'Found black canvas backpack',
            eventDate: now,
            status: ItemStatus.active,
            reporterId: 'u-priya',
            reporterName: 'Priya S.',
            createdAt: now,
            updatedAt: now,
          ),
        ],
      );
      addTearDown(itemsRepo.dispose);

      await tester.pumpWidget(
        wrapWithScope(child: const MatchesScreen(), itemsRepo: itemsRepo),
      );
      await tester.pumpAndSettle();

      expect(find.text('Your matches'), findsOneWidget);
      expect(find.text('Black backpack'), findsOneWidget);
      expect(find.textContaining('% match'), findsOneWidget);
    });

    testWidgets('NotificationsScreen lists unread alerts and marks all read', (
      tester,
    ) async {
      final now = DateTime.now();
      final itemsRepo = FakeItemsRepository(
        initialNotifications: [
          AppNotification(
            id: 'n1',
            userId: 'u-alex',
            title: 'New 92% match',
            body: 'Black backpack',
            type: AppNotificationType.match,
            read: false,
            createdAt: now,
          ),
        ],
      );
      addTearDown(itemsRepo.dispose);

      await tester.pumpWidget(
        wrapWithScope(child: const NotificationsScreen(), itemsRepo: itemsRepo),
      );
      await tester.pumpAndSettle();

      expect(find.text('New 92% match'), findsOneWidget);
      expect(find.text('Mark all read'), findsOneWidget);

      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();
      expect(find.text('Mark all read'), findsNothing);
    });

    testWidgets('ItemDetailsScreen lets owner accept claim and resolve report', (
      tester,
    ) async {
      final itemsRepo = FakeItemsRepository();
      addTearDown(itemsRepo.dispose);

      // Submit claim as another user on Alex's Silver keys
      final lostKeys = await itemsRepo.getItemById('item-lost-1');
      expect(lostKeys, isNotNull);

      await itemsRepo.submitClaim(
        SubmitClaimParams(
          item: lostKeys!,
          claimantId: 'u-finder',
          claimantName: 'Sam Finder',
          verificationNote: 'Has brass tag attached',
          contactInfo: 'sam@example.com',
        ),
      );

      await tester.pumpWidget(
        wrapWithScope(
          child: const ItemDetailsScreen(itemId: 'item-lost-1'),
          itemsRepo: itemsRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Claims & responses'), findsOneWidget);
      await tester.ensureVisible(find.text('Accept'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();
      expect(find.text('Resolved'), findsOneWidget);
    });

    testWidgets('AssistantScreen finds matching live items from prompt', (
      tester,
    ) async {
      final itemsRepo = FakeItemsRepository();
      addTearDown(itemsRepo.dispose);

      await tester.pumpWidget(
        wrapWithScope(child: const AssistantScreen(), itemsRepo: itemsRepo),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField),
        'black backpack library',
      );
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();

      expect(find.text('Black backpack'), findsOneWidget);
      expect(find.text('Search matching items'), findsOneWidget);
    });
  });
}

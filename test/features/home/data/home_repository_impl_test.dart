import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/features/home/data/repositories/home_repository_impl.dart';
import 'package:kandit/features/home/domain/entities/home_item_summary.dart';
import 'package:kandit/features/items/domain/entities/app_notification.dart';
import 'package:kandit/features/items/domain/entities/item_match.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';

import '../../../helpers/fake_items_repository.dart';

void main() {
  group('HomeRepositoryImpl', () {
    test('aggregates recent lost/found items, top AI match, and unread count', () async {
      final now = DateTime(2026, 12, 23, 10);
      final itemsRepo = FakeItemsRepository(
        initialMatches: [
          ItemMatch(
            id: 'm1',
            userId: 'u-alex',
            sourceItemId: 'item-lost-1',
            sourceItemTitle: 'Silver keys',
            matchedItemId: 'item-found-1',
            matchedItemTitle: 'Black backpack',
            matchedItemLocation: 'Library',
            matchedItemType: ItemReportType.found,
            matchedItemCategory: ItemCategory.bags,
            confidencePercent: 92,
            subtitle: 'Black backpack at Library',
            createdAt: now,
          ),
        ],
        initialNotifications: [
          AppNotification(
            id: 'n1',
            userId: 'u-alex',
            title: 'AI match: 92%',
            body: 'Black backpack · Library',
            type: AppNotificationType.match,
            read: false,
            createdAt: now,
          ),
          AppNotification(
            id: 'n2',
            userId: 'u-alex',
            title: 'Report published',
            body: 'Silver keys · Cafeteria',
            type: AppNotificationType.report,
            read: true,
            createdAt: now,
          ),
        ],
      );
      addTearDown(itemsRepo.dispose);

      final repo = HomeRepositoryImpl(itemsRepo);
      final feed = await repo.getHomeFeed(userId: 'u-alex');

      expect(feed.recentlyFound, hasLength(2));
      expect(feed.recentlyLost, hasLength(2));
      expect(feed.recentlyFound.first.type, HomeItemType.found);
      expect(feed.aiMatch?.confidencePercent, 92);
      expect(feed.unreadNotificationCount, 1);
      expect(feed.matchCount, 1);
    });
  });
}

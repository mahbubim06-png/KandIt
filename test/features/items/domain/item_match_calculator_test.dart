import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/domain/services/item_match_calculator.dart';

void main() {
  group('ItemMatchCalculator', () {
    final now = DateTime(2026, 12, 23, 10);

    test('scores opposite-type items with matching category, title, and location', () {
      final lost = LostFoundItem(
        id: 'lost-1',
        title: 'Black backpack',
        type: ItemReportType.lost,
        category: ItemCategory.bags,
        location: 'Library 2nd floor',
        description: 'Black canvas backpack with purple keychain',
        eventDate: now,
        status: ItemStatus.active,
        reporterId: 'u1',
        reporterName: 'Alex',
        createdAt: now,
        updatedAt: now,
      );

      final foundMatch = LostFoundItem(
        id: 'found-1',
        title: 'Black backpack',
        type: ItemReportType.found,
        category: ItemCategory.bags,
        location: 'Library 2nd floor',
        description: 'Canvas backpack with keychain',
        eventDate: now,
        status: ItemStatus.active,
        reporterId: 'u2',
        reporterName: 'Priya',
        createdAt: now,
        updatedAt: now,
      );

      final unrelated = LostFoundItem(
        id: 'found-2',
        title: 'Silver keys',
        type: ItemReportType.found,
        category: ItemCategory.keys,
        location: 'Gym',
        description: 'Three metal keys',
        eventDate: now,
        status: ItemStatus.active,
        reporterId: 'u3',
        reporterName: 'Sam',
        createdAt: now,
        updatedAt: now,
      );

      final scoreMatch = ItemMatchCalculator.scorePair(lost, foundMatch);
      final scoreUnrelated = ItemMatchCalculator.scorePair(lost, unrelated);

      expect(scoreMatch, greaterThanOrEqualTo(85));
      expect(scoreUnrelated, lessThan(20));

      final candidates = ItemMatchCalculator.findMatchesFor(
        lost,
        [unrelated, foundMatch],
      );
      expect(candidates, hasLength(1));
      expect(candidates.first.counterpartItem.id, 'found-1');
    });

    test('ignores same-type items and same-reporter items', () {
      final a = LostFoundItem(
        id: 'a',
        title: 'Silver keys',
        type: ItemReportType.lost,
        category: ItemCategory.keys,
        location: 'Cafeteria',
        description: 'Keys on metal ring',
        eventDate: now,
        status: ItemStatus.active,
        reporterId: 'u1',
        reporterName: 'Alex',
        createdAt: now,
        updatedAt: now,
      );

      final sameType = a.copyWith(id: 'b', reporterId: 'u2');
      final sameOwner = a.copyWith(id: 'c', type: ItemReportType.found);

      expect(ItemMatchCalculator.scorePair(a, sameType), 0);
      expect(
        ItemMatchCalculator.findMatchesFor(a, [sameType, sameOwner]),
        isEmpty,
      );
    });
  });
}

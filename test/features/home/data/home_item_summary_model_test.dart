import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/features/home/data/models/home_item_summary_model.dart';
import 'package:kandit/features/home/domain/entities/home_item_summary.dart';

void main() {
  group('HomeItemSummaryModel', () {
    test('parses lost and found fields and computes subtitle', () {
      final now = DateTime(2026, 12, 22, 12);
      final found = HomeItemSummaryModel.fromMap(
        {
          'title': 'Black backpack',
          'location': 'Library',
          'type': 'found',
          'category': 'Bags',
          'timeAgoLabel': 'Today',
          'imageUrl': 'https://example.com/bag.png',
        },
        id: 'item-1',
      );

      expect(found.id, 'item-1');
      expect(found.type, HomeItemType.found);
      expect(found.subtitle, 'Library · Today');
      expect(found.imageUrl, 'https://example.com/bag.png');

      final lost = HomeItemSummaryModel.fromMap(
        {
          'title': 'Silver keys',
          'locationName': 'Cafeteria',
          'type': 'lost',
          'category': 'Keys',
        },
        id: 'item-2',
      );

      expect(lost.type, HomeItemType.lost);
      expect(lost.location, 'Cafeteria');
      expect(lost.subtitle, 'Cafeteria');
      expect(
        lost.placeholderAsset,
        'assets/images/placeholders/silver_keys.png',
      );

      expect(
        HomeItemSummaryModel.formatRelativeTime(
          DateTime(2026, 12, 22, 8),
          now: now,
        ),
        'Today',
      );
      expect(
        HomeItemSummaryModel.formatRelativeTime(
          DateTime(2026, 12, 21, 18),
          now: now,
        ),
        'Yesterday',
      );
      expect(
        HomeItemSummaryModel.formatRelativeTime(
          DateTime(2026, 12, 20, 10),
          now: now,
        ),
        '2 days ago',
      );
    });
  });
}

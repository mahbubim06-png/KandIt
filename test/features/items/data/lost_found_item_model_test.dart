import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/features/items/data/models/lost_found_item_model.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';

void main() {
  group('LostFoundItemModel', () {
    test('parses map fields and builds searchable create payload', () {
      final now = DateTime(2026, 12, 23, 10, 30);
      final item = LostFoundItemModel.fromMap(
        {
          'title': 'Black backpack',
          'type': 'found',
          'category': 'Bags',
          'location': 'Library, 2nd floor',
          'description': 'Black canvas backpack with purple keychain',
          'status': 'active',
          'reporterId': 'u-priya',
          'reporterName': 'Priya S.',
          'imageLabels': ['black', 'backpack'],
          'claimCount': 2,
          'createdAt': now,
          'updatedAt': now,
        },
        id: 'item-1',
      );

      expect(item.id, 'item-1');
      expect(item.type, ItemReportType.found);
      expect(item.category, ItemCategory.bags);
      expect(item.status, ItemStatus.active);
      expect(item.claimCount, 2);
      expect(item.imageLabels, ['black', 'backpack']);

      final createMap = item.toCreateMap();
      expect(createMap['titleLower'], 'black backpack');
      expect(createMap['type'], 'found');
      expect(createMap['category'], 'Bags');
      expect(createMap['keywords'], contains('backpack'));
      expect(createMap['keywords'], contains('library'));
    });
  });
}

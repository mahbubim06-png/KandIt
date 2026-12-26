import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/item_match.dart';
import '../../domain/entities/lost_found_item.dart';

/// Firestore serialization wrapper for [ItemMatch].
class ItemMatchModel extends ItemMatch {
  const ItemMatchModel({
    required super.id,
    required super.userId,
    required super.sourceItemId,
    required super.sourceItemTitle,
    required super.matchedItemId,
    required super.matchedItemTitle,
    required super.matchedItemLocation,
    required super.matchedItemType,
    required super.matchedItemCategory,
    required super.confidencePercent,
    required super.subtitle,
    required super.createdAt,
    super.matchedItemImageUrl,
    super.dismissed = false,
  });

  factory ItemMatchModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return ItemMatchModel.fromMap(doc.data() ?? const {}, id: doc.id);
  }

  factory ItemMatchModel.fromMap(
    Map<String, dynamic> map, {
    required String id,
  }) {
    final rawType = (map['matchedItemType'] as String? ?? 'found').toLowerCase();
    final matchedType =
        rawType == 'lost' ? ItemReportType.lost : ItemReportType.found;

    final rawCreated = map['createdAt'];
    final createdAt = rawCreated is Timestamp
        ? rawCreated.toDate()
        : rawCreated is DateTime
            ? rawCreated
            : DateTime.now();

    return ItemMatchModel(
      id: id,
      userId: (map['userId'] as String?) ?? '',
      sourceItemId: (map['sourceItemId'] as String?) ?? '',
      sourceItemTitle: (map['sourceItemTitle'] as String?) ?? '',
      matchedItemId: (map['matchedItemId'] as String?) ?? '',
      matchedItemTitle: (map['matchedItemTitle'] as String?) ?? '',
      matchedItemLocation: (map['matchedItemLocation'] as String?) ?? '',
      matchedItemType: matchedType,
      matchedItemCategory:
          ItemCategory.fromLabel(map['matchedItemCategory'] as String?),
      matchedItemImageUrl: map['matchedItemImageUrl'] as String?,
      confidencePercent: (map['confidencePercent'] as num?)?.toInt() ??
          (map['confidence'] as num?)?.toInt() ??
          0,
      subtitle: (map['subtitle'] as String?) ?? '',
      dismissed: (map['dismissed'] as bool?) ?? false,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toCreateMap() {
    return <String, dynamic>{
      'userId': userId,
      'sourceItemId': sourceItemId,
      'sourceItemTitle': sourceItemTitle,
      'matchedItemId': matchedItemId,
      'matchedItemTitle': matchedItemTitle,
      'matchedItemLocation': matchedItemLocation,
      'matchedItemType': matchedItemType.name,
      'matchedItemCategory': matchedItemCategory.label,
      if (matchedItemImageUrl != null && matchedItemImageUrl!.isNotEmpty)
        'matchedItemImageUrl': matchedItemImageUrl,
      'confidencePercent': confidencePercent,
      'subtitle': subtitle,
      'dismissed': dismissed,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

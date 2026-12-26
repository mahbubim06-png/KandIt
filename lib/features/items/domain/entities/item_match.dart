import 'lost_found_item.dart';

/// Persisted smart match linking one user's report to a counterpart report.
class ItemMatch {
  const ItemMatch({
    required this.id,
    required this.userId,
    required this.sourceItemId,
    required this.sourceItemTitle,
    required this.matchedItemId,
    required this.matchedItemTitle,
    required this.matchedItemLocation,
    required this.matchedItemType,
    required this.matchedItemCategory,
    required this.confidencePercent,
    required this.subtitle,
    required this.createdAt,
    this.matchedItemImageUrl,
    this.dismissed = false,
  });

  final String id;
  final String userId;
  final String sourceItemId;
  final String sourceItemTitle;
  final String matchedItemId;
  final String matchedItemTitle;
  final String matchedItemLocation;
  final ItemReportType matchedItemType;
  final ItemCategory matchedItemCategory;
  final String? matchedItemImageUrl;
  final int confidencePercent;
  final String subtitle;
  final bool dismissed;
  final DateTime createdAt;

  String get relativeDateLabel => LostFoundItem.formatRelativeDate(createdAt);

  String get cardSubtitle => '$matchedItemLocation · $relativeDateLabel';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemMatch &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          userId == other.userId &&
          sourceItemId == other.sourceItemId &&
          matchedItemId == other.matchedItemId &&
          confidencePercent == other.confidencePercent &&
          dismissed == other.dismissed &&
          createdAt == other.createdAt;

  @override
  int get hashCode => Object.hash(
        id,
        userId,
        sourceItemId,
        matchedItemId,
        confidencePercent,
        dismissed,
        createdAt,
      );
}

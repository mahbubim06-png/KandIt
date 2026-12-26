import 'home_item_summary.dart';

/// Highlighted AI match banner shown on the Home Screen.
class AiMatchHighlight {
  const AiMatchHighlight({
    required this.id,
    required this.matchedItemId,
    required this.confidencePercent,
    required this.title,
    required this.subtitle,
  });

  final String id;
  final String matchedItemId;
  final int confidencePercent;
  final String title;
  final String subtitle;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AiMatchHighlight &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          matchedItemId == other.matchedItemId &&
          confidencePercent == other.confidencePercent &&
          title == other.title &&
          subtitle == other.subtitle;

  @override
  int get hashCode => Object.hash(
        id,
        matchedItemId,
        confidencePercent,
        title,
        subtitle,
      );
}

/// Aggregated payload powering the Phase 3 User Home Screen.
class HomeFeed {
  const HomeFeed({
    this.aiMatch,
    this.recentlyFound = const [],
    this.recentlyLost = const [],
    this.unreadNotificationCount = 0,
    this.matchCount = 0,
    this.isPreviewData = false,
  });

  final AiMatchHighlight? aiMatch;
  final List<HomeItemSummary> recentlyFound;
  final List<HomeItemSummary> recentlyLost;
  final int unreadNotificationCount;
  final int matchCount;
  final bool isPreviewData;

  bool get isEmpty =>
      aiMatch == null && recentlyFound.isEmpty && recentlyLost.isEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeFeed &&
          runtimeType == other.runtimeType &&
          aiMatch == other.aiMatch &&
          _listEquals(recentlyFound, other.recentlyFound) &&
          _listEquals(recentlyLost, other.recentlyLost) &&
          unreadNotificationCount == other.unreadNotificationCount &&
          matchCount == other.matchCount &&
          isPreviewData == other.isPreviewData;

  @override
  int get hashCode => Object.hash(
        aiMatch,
        Object.hashAll(recentlyFound),
        Object.hashAll(recentlyLost),
        unreadNotificationCount,
        matchCount,
        isPreviewData,
      );

  static bool _listEquals<T>(List<T> a, List<T> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

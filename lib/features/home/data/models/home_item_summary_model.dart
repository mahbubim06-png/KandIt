import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/home_item_summary.dart';

/// Firestore serialization wrapper for [HomeItemSummary].
class HomeItemSummaryModel extends HomeItemSummary {
  const HomeItemSummaryModel({
    required super.id,
    required super.title,
    required super.location,
    required super.type,
    required super.category,
    super.timeAgoLabel,
    super.imageUrl,
    super.placeholderAsset,
    super.reportedAt,
    super.description,
    super.reporterName,
    super.latitude,
    super.longitude,
  });

  factory HomeItemSummaryModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return HomeItemSummaryModel.fromMap(data, id: doc.id);
  }

  factory HomeItemSummaryModel.fromMap(
    Map<String, dynamic> map, {
    required String id,
  }) {
    final rawType = (map['type'] as String? ?? 'found').toLowerCase().trim();
    final type = rawType == 'lost' ? HomeItemType.lost : HomeItemType.found;

    final reportedAt = _parseDate(map['reportedAt']) ?? _parseDate(map['createdAt']);
    final explicitTime = (map['timeAgoLabel'] as String?)?.trim();
    final timeAgoLabel = (explicitTime != null && explicitTime.isNotEmpty)
        ? explicitTime
        : formatRelativeTime(reportedAt);

    final photoUrls = map['photoUrls'];
    final firstPhotoUrl = photoUrls is List && photoUrls.isNotEmpty
        ? photoUrls.first as String?
        : null;

    final category = ((map['category'] as String?) ?? 'More').trim();

    return HomeItemSummaryModel(
      id: id,
      title: ((map['title'] as String?) ?? 'Reported item').trim(),
      location: ((map['location'] as String?) ??
              (map['locationName'] as String?) ??
              'Campus')
          .trim(),
      type: type,
      category: category.isEmpty ? 'More' : category,
      timeAgoLabel: timeAgoLabel,
      imageUrl: (map['imageUrl'] as String?) ??
          (map['photoUrl'] as String?) ??
          firstPhotoUrl,
      placeholderAsset:
          (map['placeholderAsset'] as String?) ?? _placeholderFor(category),
      reportedAt: reportedAt,
      description: map['description'] as String?,
      reporterName: map['reporterName'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }

  static DateTime? _parseDate(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  static String? formatRelativeTime(DateTime? timestamp, {DateTime? now}) {
    if (timestamp == null) return null;
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final date = DateTime(timestamp.year, timestamp.month, timestamp.day);
    final diffDays = today.difference(date).inDays;

    if (diffDays <= 0) return 'Today';
    if (diffDays == 1) return 'Yesterday';
    if (diffDays < 7) return '$diffDays days ago';
    final weeks = diffDays ~/ 7;
    return weeks == 1 ? '1 week ago' : '$weeks weeks ago';
  }

  static String _placeholderFor(String category) {
    switch (category.toLowerCase()) {
      case 'keys':
        return 'assets/images/placeholders/silver_keys.png';
      case 'bags':
        return 'assets/images/placeholders/black_backpack.png';
      default:
        return 'assets/images/placeholders/blue_bottle.png';
    }
  }
}

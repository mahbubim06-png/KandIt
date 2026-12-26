import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/lost_found_item.dart';
import '../../domain/services/item_match_calculator.dart';

/// Firestore serialization wrapper for [LostFoundItem].
class LostFoundItemModel extends LostFoundItem {
  const LostFoundItemModel({
    required super.id,
    required super.title,
    required super.type,
    required super.category,
    required super.location,
    required super.description,
    required super.eventDate,
    required super.status,
    required super.reporterId,
    required super.reporterName,
    required super.createdAt,
    required super.updatedAt,
    super.currentLocation,
    super.latitude,
    super.longitude,
    super.locationSource,
    super.imageUrl,
    super.imageLabels = const [],
    super.reporterEmail,
    super.claimCount = 0,
  });

  factory LostFoundItemModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return LostFoundItemModel.fromMap(doc.data() ?? const {}, id: doc.id);
  }

  factory LostFoundItemModel.fromMap(
    Map<String, dynamic> map, {
    required String id,
  }) {
    final now = DateTime.now();
    final rawType = (map['type'] as String? ?? 'found').toLowerCase().trim();
    final type =
        rawType == 'lost' ? ItemReportType.lost : ItemReportType.found;

    final rawStatus = (map['status'] as String? ?? 'active').toLowerCase().trim();
    final status = switch (rawStatus) {
      'claimed' => ItemStatus.claimed,
      'resolved' => ItemStatus.resolved,
      _ => ItemStatus.active,
    };

    final rawLabels = map['imageLabels'];
    final imageLabels = rawLabels is List
        ? rawLabels.whereType<String>().toList()
        : const <String>[];

    final createdAt = _parseDate(map['createdAt']) ?? now;
    final updatedAt = _parseDate(map['updatedAt']) ?? createdAt;
    final eventDate = _parseDate(map['eventDate']) ?? createdAt;
    final geoPoint = map['geoPoint'];
    final latitude = (map['latitude'] as num?)?.toDouble() ??
        (geoPoint is GeoPoint ? geoPoint.latitude : null);
    final longitude = (map['longitude'] as num?)?.toDouble() ??
        (geoPoint is GeoPoint ? geoPoint.longitude : null);

    return LostFoundItemModel(
      id: id,
      title: ((map['title'] as String?) ?? 'Reported item').trim(),
      type: type,
      category: ItemCategory.fromLabel(map['category'] as String?),
      location: ((map['location'] as String?) ??
              (map['locationName'] as String?) ??
              'Unspecified location')
          .trim(),
      description: ((map['description'] as String?) ?? '').trim(),
      currentLocation: (map['currentLocation'] as String?)?.trim(),
      latitude: latitude,
      longitude: longitude,
      locationSource: (map['locationSource'] as String?)?.trim(),
      eventDate: eventDate,
      imageUrl: (map['imageUrl'] as String?)?.trim(),
      imageLabels: imageLabels,
      status: status,
      reporterId: (map['reporterId'] as String?) ?? '',
      reporterName:
          ((map['reporterName'] as String?) ?? 'KandIt Member').trim(),
      reporterEmail: (map['reporterEmail'] as String?)?.trim(),
      claimCount: (map['claimCount'] as num?)?.toInt() ?? 0,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toCreateMap() {
    final keywords = ItemMatchCalculator.buildKeywords(
      title: title,
      category: category,
      location: location,
      description: description,
      imageLabels: imageLabels,
    );

    return <String, dynamic>{
      'title': title,
      'titleLower': title.toLowerCase(),
      'type': type.name,
      'category': category.label,
      'location': location,
      'description': description,
      if (currentLocation != null && currentLocation!.isNotEmpty)
        'currentLocation': currentLocation,
      if (latitude != null && longitude != null) ...{
        'latitude': latitude,
        'longitude': longitude,
        'locationSource': (locationSource == 'gps') ? 'gps' : 'manual',
      },
      'eventDate': Timestamp.fromDate(eventDate),
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
      'imageLabels': imageLabels,
      'keywords': keywords,
      'status': status.name,
      'reporterId': reporterId,
      'reporterName': reporterName,
      'claimCount': claimCount,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static DateTime? _parseDate(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }
}

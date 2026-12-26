/// Whether a report is for a lost item or a found item.
enum ItemReportType { lost, found }

/// Supported item categories matching the KandIt design system.
enum ItemCategory {
  bags('Bags', 'assets/icons/bag.svg'),
  keys('Keys', 'assets/icons/key.svg'),
  phones('Phones', 'assets/icons/phone.svg'),
  ids('IDs', 'assets/icons/doc.svg'),
  more('More', 'assets/icons/tag.svg');

  const ItemCategory(this.label, this.iconAsset);

  final String label;
  final String iconAsset;

  static ItemCategory fromLabel(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final value in ItemCategory.values) {
      if (value.label.toLowerCase() == normalized ||
          value.name.toLowerCase() == normalized) {
        return value;
      }
    }
    return ItemCategory.more;
  }
}

/// Lifecycle status of a reported item.
enum ItemStatus { active, claimed, resolved }

/// Complete Lost & Found item entity persisted in Cloud Firestore.
class LostFoundItem {
  const LostFoundItem({
    required this.id,
    required this.title,
    required this.type,
    required this.category,
    required this.location,
    required this.description,
    required this.eventDate,
    required this.status,
    required this.reporterId,
    required this.reporterName,
    required this.createdAt,
    required this.updatedAt,
    this.currentLocation,
    this.latitude,
    this.longitude,
    this.locationSource,
    this.imageUrl,
    this.imageLabels = const [],
    this.reporterEmail,
    this.claimCount = 0,
  });

  final String id;
  final String title;
  final ItemReportType type;
  final ItemCategory category;
  final String location;
  final String description;
  final String? currentLocation;
  final double? latitude;
  final double? longitude;
  final String? locationSource;
  final DateTime eventDate;
  final String? imageUrl;
  final List<String> imageLabels;
  final ItemStatus status;
  final String reporterId;
  final String reporterName;
  final String? reporterEmail;
  final int claimCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasCoordinates => latitude != null && longitude != null;

  bool isOwnedBy(String? uid) =>
      uid != null && uid.isNotEmpty && reporterId == uid;

  String get typeLabel => type == ItemReportType.found ? 'Found' : 'Lost';

  String get relativeDateLabel => formatRelativeDate(createdAt);

  String get homeSubtitle => '$location · $relativeDateLabel';

  String get discoverSubtitle => '$typeLabel · $location';

  String get reportedMetaLabel {
    final hour = createdAt.hour.toString().padLeft(2, '0');
    final minute = createdAt.minute.toString().padLeft(2, '0');
    return '$relativeDateLabel, $hour:$minute · Reported by $reporterName';
  }

  LostFoundItem copyWith({
    String? id,
    String? title,
    ItemReportType? type,
    ItemCategory? category,
    String? location,
    String? description,
    String? currentLocation,
    double? latitude,
    double? longitude,
    String? locationSource,
    DateTime? eventDate,
    String? imageUrl,
    List<String>? imageLabels,
    ItemStatus? status,
    String? reporterId,
    String? reporterName,
    String? reporterEmail,
    int? claimCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return LostFoundItem(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      category: category ?? this.category,
      location: location ?? this.location,
      description: description ?? this.description,
      currentLocation: currentLocation ?? this.currentLocation,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationSource: locationSource ?? this.locationSource,
      eventDate: eventDate ?? this.eventDate,
      imageUrl: imageUrl ?? this.imageUrl,
      imageLabels: imageLabels ?? this.imageLabels,
      status: status ?? this.status,
      reporterId: reporterId ?? this.reporterId,
      reporterName: reporterName ?? this.reporterName,
      reporterEmail: reporterEmail ?? this.reporterEmail,
      claimCount: claimCount ?? this.claimCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static String formatRelativeDate(DateTime timestamp, {DateTime? now}) {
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

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LostFoundItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          type == other.type &&
          category == other.category &&
          location == other.location &&
          description == other.description &&
          currentLocation == other.currentLocation &&
          latitude == other.latitude &&
          longitude == other.longitude &&
          locationSource == other.locationSource &&
          eventDate == other.eventDate &&
          imageUrl == other.imageUrl &&
          status == other.status &&
          reporterId == other.reporterId &&
          reporterName == other.reporterName &&
          reporterEmail == other.reporterEmail &&
          claimCount == other.claimCount &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
        id,
        title,
        type,
        category,
        location,
        description,
        currentLocation,
        latitude,
        longitude,
        locationSource,
        eventDate,
        imageUrl,
        status,
        reporterId,
        reporterName,
        reporterEmail,
        claimCount,
        createdAt,
        updatedAt,
      );
}

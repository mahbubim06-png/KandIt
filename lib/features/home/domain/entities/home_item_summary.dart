/// Distinguishes whether a reported item on the Home feed is lost or found.
enum HomeItemType { lost, found }

/// Quick-browse categories shown in the Home Screen grid.
enum HomeCategory {
  bags('Bags', 'assets/icons/bag.svg'),
  keys('Keys', 'assets/icons/key.svg'),
  phones('Phones', 'assets/icons/phone.svg'),
  ids('IDs', 'assets/icons/doc.svg'),
  more('More', 'assets/icons/tag.svg');

  const HomeCategory(this.label, this.iconAsset);

  final String label;
  final String iconAsset;
}

/// Lightweight summary of a lost or found item displayed on the Home feed and
/// discovery grids.
class HomeItemSummary {
  const HomeItemSummary({
    required this.id,
    required this.title,
    required this.location,
    required this.type,
    required this.category,
    this.timeAgoLabel,
    this.imageUrl,
    this.placeholderAsset,
    this.reportedAt,
    this.description,
    this.reporterName,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String title;
  final String location;
  final HomeItemType type;
  final String category;
  final String? timeAgoLabel;
  final String? imageUrl;
  final String? placeholderAsset;
  final DateTime? reportedAt;
  final String? description;
  final String? reporterName;
  final double? latitude;
  final double? longitude;

  bool get hasCoordinates => latitude != null && longitude != null;

  /// Formatted subtitle matching Figma photo tiles (`Location · Time` or `Location`).
  String get subtitle {
    final time = timeAgoLabel?.trim();
    if (time != null && time.isNotEmpty) {
      return '$location · $time';
    }
    return location;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeItemSummary &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          location == other.location &&
          type == other.type &&
          category == other.category &&
          timeAgoLabel == other.timeAgoLabel &&
          imageUrl == other.imageUrl &&
          placeholderAsset == other.placeholderAsset &&
          reportedAt == other.reportedAt &&
          description == other.description &&
          reporterName == other.reporterName &&
          latitude == other.latitude &&
          longitude == other.longitude;

  @override
  int get hashCode => Object.hash(
        id,
        title,
        location,
        type,
        category,
        timeAgoLabel,
        imageUrl,
        placeholderAsset,
        reportedAt,
        description,
        reporterName,
        latitude,
        longitude,
      );
}

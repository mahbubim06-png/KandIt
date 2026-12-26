/// Kind of notification event delivered to a KandIt user.
enum AppNotificationType { match, claim, report }

/// Real-time user notification persisted in Cloud Firestore.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.read,
    required this.createdAt,
    this.itemId,
  });

  final String id;
  final String userId;
  final String title;
  final String body;
  final AppNotificationType type;
  final String? itemId;
  final bool read;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppNotification &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          userId == other.userId &&
          title == other.title &&
          body == other.body &&
          type == other.type &&
          itemId == other.itemId &&
          read == other.read &&
          createdAt == other.createdAt;

  @override
  int get hashCode => Object.hash(
        id,
        userId,
        title,
        body,
        type,
        itemId,
        read,
        createdAt,
      );
}

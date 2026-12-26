import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/app_notification.dart';

/// Firestore serialization wrapper for [AppNotification].
class AppNotificationModel extends AppNotification {
  const AppNotificationModel({
    required super.id,
    required super.userId,
    required super.title,
    required super.body,
    required super.type,
    required super.read,
    required super.createdAt,
    super.itemId,
  });

  factory AppNotificationModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return AppNotificationModel.fromMap(doc.data() ?? const {}, id: doc.id);
  }

  factory AppNotificationModel.fromMap(
    Map<String, dynamic> map, {
    required String id,
  }) {
    final rawType = (map['type'] as String? ?? 'report').toLowerCase();
    final type = switch (rawType) {
      'match' => AppNotificationType.match,
      'claim' => AppNotificationType.claim,
      _ => AppNotificationType.report,
    };

    final rawCreated = map['createdAt'];
    final createdAt = rawCreated is Timestamp
        ? rawCreated.toDate()
        : rawCreated is DateTime
            ? rawCreated
            : DateTime.now();

    return AppNotificationModel(
      id: id,
      userId: (map['userId'] as String?) ?? '',
      title: (map['title'] as String?) ?? 'Update',
      body: (map['body'] as String?) ?? '',
      type: type,
      itemId: map['itemId'] as String?,
      read: (map['read'] as bool?) ?? false,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toCreateMap() {
    return <String, dynamic>{
      'userId': userId,
      'title': title,
      'body': body,
      'type': type.name,
      if (itemId != null && itemId!.isNotEmpty) 'itemId': itemId,
      'read': read,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

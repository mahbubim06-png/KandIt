import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/entities/item_claim.dart';
import '../../domain/entities/item_match.dart';
import '../../domain/entities/lost_found_item.dart';
import '../../domain/repositories/items_repository.dart';
import '../../domain/services/item_match_calculator.dart';
import '../models/app_notification_model.dart';
import '../models/item_claim_model.dart';
import '../models/item_match_model.dart';
import '../models/lost_found_item_model.dart';
import 'items_storage_datasource.dart';

/// Cloud Firestore datasource for items, claims, smart matches, and
/// notifications.
class ItemsFirestoreDataSource {
  const ItemsFirestoreDataSource({
    required FirebaseFirestore firestore,
    required ItemsStorageDataSource storage,
  })  : _firestore = firestore,
        _storage = storage;

  static const String itemsCollection = 'items';
  static const String claimsCollection = 'claims';
  static const String matchesCollection = 'matches';
  static const String notificationsCollection = 'notifications';

  final FirebaseFirestore _firestore;
  final ItemsStorageDataSource _storage;

  CollectionReference<Map<String, dynamic>> get _items =>
      _firestore.collection(itemsCollection);
  CollectionReference<Map<String, dynamic>> get _claims =>
      _firestore.collection(claimsCollection);
  CollectionReference<Map<String, dynamic>> get _matches =>
      _firestore.collection(matchesCollection);
  CollectionReference<Map<String, dynamic>> get _notifications =>
      _firestore.collection(notificationsCollection);

  Stream<List<LostFoundItem>> watchRecentItems({int limit = 40}) {
    return _items
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(LostFoundItemModel.fromFirestore)
              .where((item) => item.status != ItemStatus.resolved)
              .toList(),
        );
  }

  Stream<List<LostFoundItem>> watchUserItems(String userId) {
    return _items
        .where('reporterId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(LostFoundItemModel.fromFirestore).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<LostFoundItem?> getItemById(String itemId) async {
    final doc = await _items.doc(itemId).get();
    if (!doc.exists) return null;
    return LostFoundItemModel.fromFirestore(doc);
  }

  Future<LostFoundItem> createItemReport(CreateItemReportParams params) async {
    final docRef = _items.doc();
    String? imageUrl;
    if (params.imageBytes != null && params.imageBytes!.isNotEmpty) {
      imageUrl = await _storage.uploadItemPhoto(
        reporterId: params.reporterId,
        itemId: docRef.id,
        bytes: params.imageBytes!,
        fileName: params.imageFileName,
      );
    }

    final now = DateTime.now();
    final model = LostFoundItemModel(
      id: docRef.id,
      title: params.title.trim(),
      type: params.type,
      category: params.category,
      location: params.location.trim(),
      description: params.description.trim(),
      currentLocation: params.currentLocation?.trim(),
      latitude: params.latitude,
      longitude: params.longitude,
      locationSource: params.locationSource,
      eventDate: params.eventDate,
      imageUrl: imageUrl,
      imageLabels: params.imageLabels,
      status: ItemStatus.active,
      reporterId: params.reporterId,
      reporterName: params.reporterName.trim().isEmpty
          ? 'KandIt Member'
          : params.reporterName.trim(),
      reporterEmail: params.reporterEmail,
      claimCount: 0,
      createdAt: now,
      updatedAt: now,
    );

    await docRef.set(model.toCreateMap());

    // Best-effort match generation & notifications so report creation never
    // fails if cross-user queries are restricted.
    await _generateMatchesAndNotifications(model);

    return model;
  }

  Future<void> updateItemStatus({
    required String itemId,
    required ItemStatus status,
  }) {
    return _items.doc(itemId).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteItem({required String itemId}) async {
    final existing = await getItemById(itemId);
    await _items.doc(itemId).delete();
    await _storage.deleteByUrlIfPossible(existing?.imageUrl);
  }

  Stream<List<ItemClaim>> watchClaimsForItem(
    String itemId, {
    required String ownerId,
  }) {
    return _claims
        .where('itemId', isEqualTo: itemId)
        .where('itemOwnerId', isEqualTo: ownerId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(ItemClaimModel.fromFirestore).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> submitClaim(SubmitClaimParams params) async {
    final claimRef = _claims.doc();
    final claimType = params.item.type == ItemReportType.found
        ? ClaimType.claimFoundItem
        : ClaimType.reportFoundForLost;

    final model = ItemClaimModel(
      id: claimRef.id,
      itemId: params.item.id,
      itemTitle: params.item.title,
      itemOwnerId: params.item.reporterId,
      claimantId: params.claimantId,
      claimantName: params.claimantName,
      claimantEmail: params.claimantEmail,
      claimType: claimType,
      verificationNote: params.verificationNote.trim(),
      contactInfo: params.contactInfo?.trim(),
      status: ClaimStatus.pending,
      createdAt: DateTime.now(),
    );

    final batch = _firestore.batch();
    batch.set(claimRef, model.toCreateMap());
    batch.update(_items.doc(params.item.id), {
      'claimCount': FieldValue.increment(1),
      'status': ItemStatus.claimed.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (params.item.reporterId.isNotEmpty &&
        params.item.reporterId != params.claimantId) {
      final notifRef = _notifications.doc();
      final isFoundItem = params.item.type == ItemReportType.found;
      batch.set(
        notifRef,
        AppNotificationModel(
          id: notifRef.id,
          userId: params.item.reporterId,
          title: isFoundItem ? 'New ownership claim' : 'Possible item found',
          body: '${params.claimantName} responded to "${params.item.title}".',
          type: AppNotificationType.claim,
          itemId: params.item.id,
          read: false,
          createdAt: DateTime.now(),
        ).toCreateMap(),
      );
    }

    await batch.commit();
  }

  Future<void> respondToClaim({
    required String claimId,
    required String itemId,
    required String claimantId,
    required String itemTitle,
    required bool accept,
  }) async {
    final batch = _firestore.batch();
    batch.update(_claims.doc(claimId), {
      'status': accept ? ClaimStatus.accepted.name : ClaimStatus.declined.name,
    });
    batch.update(_items.doc(itemId), {
      'status': accept ? ItemStatus.resolved.name : ItemStatus.active.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (claimantId.isNotEmpty) {
      final notifRef = _notifications.doc();
      batch.set(
        notifRef,
        AppNotificationModel(
          id: notifRef.id,
          userId: claimantId,
          title: accept ? 'Claim accepted' : 'Claim declined',
          body: accept
              ? 'Your response for "$itemTitle" was accepted. Coordinate handoff safely.'
              : 'Your response for "$itemTitle" was declined by the reporter.',
          type: AppNotificationType.claim,
          itemId: itemId,
          read: false,
          createdAt: DateTime.now(),
        ).toCreateMap(),
      );
    }
    await batch.commit();
  }

  Stream<List<ItemMatch>> watchUserMatches(String userId) {
    return _matches
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map(ItemMatchModel.fromFirestore)
          .where((m) => !m.dismissed)
          .toList()
        ..sort((a, b) {
          final scoreCmp = b.confidencePercent.compareTo(a.confidencePercent);
          if (scoreCmp != 0) return scoreCmp;
          return b.createdAt.compareTo(a.createdAt);
        });
      return list;
    });
  }

  Future<void> dismissMatch(String matchId) {
    return _matches.doc(matchId).update({'dismissed': true});
  }

  Stream<List<AppNotification>> watchNotifications(String userId) {
    return _notifications
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(AppNotificationModel.fromFirestore).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> markNotificationRead(String notificationId) {
    return _notifications.doc(notificationId).update({'read': true});
  }

  Future<void> markAllNotificationsRead(String userId) async {
    final snap = await _notifications
        .where('userId', isEqualTo: userId)
        .where('read', isEqualTo: false)
        .get();
    if (snap.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'read': true});
    }
    await batch.commit();
  }

  Future<void> _generateMatchesAndNotifications(LostFoundItem created) async {
    try {
      final now = DateTime.now();
      final batch = _firestore.batch();

      // Always record a confirmation notification for the reporter.
      final reportNotifRef = _notifications.doc();
      batch.set(
        reportNotifRef,
        AppNotificationModel(
          id: reportNotifRef.id,
          userId: created.reporterId,
          title: 'Report published',
          body: '${created.title} · ${created.location}',
          type: AppNotificationType.report,
          itemId: created.id,
          read: false,
          createdAt: now,
        ).toCreateMap(),
      );

      final oppositeType = created.type == ItemReportType.lost
          ? ItemReportType.found
          : ItemReportType.lost;
      final candidatesSnap = await _items
          .where('type', isEqualTo: oppositeType.name)
          .limit(50)
          .get();

      final pool = candidatesSnap.docs.map(LostFoundItemModel.fromFirestore);
      final matches = ItemMatchCalculator.findMatchesFor(created, pool);

      for (final match in matches.take(5)) {
        final counterpart = match.counterpartItem;
        final reporterMatchRef = _matches.doc('${created.id}_${counterpart.id}');
        batch.set(
          reporterMatchRef,
          ItemMatchModel(
            id: reporterMatchRef.id,
            userId: created.reporterId,
            sourceItemId: created.id,
            sourceItemTitle: created.title,
            matchedItemId: counterpart.id,
            matchedItemTitle: counterpart.title,
            matchedItemLocation: counterpart.location,
            matchedItemType: counterpart.type,
            matchedItemCategory: counterpart.category,
            matchedItemImageUrl: counterpart.imageUrl,
            confidencePercent: match.confidencePercent,
            subtitle:
                '${counterpart.title} (${counterpart.typeLabel}) at ${counterpart.location}',
            createdAt: now,
          ).toCreateMap(),
        );

        final ownerMatchRef = _matches.doc('${counterpart.id}_${created.id}');
        batch.set(
          ownerMatchRef,
          ItemMatchModel(
            id: ownerMatchRef.id,
            userId: counterpart.reporterId,
            sourceItemId: counterpart.id,
            sourceItemTitle: counterpart.title,
            matchedItemId: created.id,
            matchedItemTitle: created.title,
            matchedItemLocation: created.location,
            matchedItemType: created.type,
            matchedItemCategory: created.category,
            matchedItemImageUrl: created.imageUrl,
            confidencePercent: match.confidencePercent,
            subtitle:
                '${created.title} (${created.typeLabel}) at ${created.location}',
            createdAt: now,
          ).toCreateMap(),
        );

        if (match.confidencePercent >= 50) {
          final ownerNotifRef = _notifications.doc();
          batch.set(
            ownerNotifRef,
            AppNotificationModel(
              id: ownerNotifRef.id,
              userId: counterpart.reporterId,
              title: 'New ${match.confidencePercent}% match',
              body: '${created.title} · ${created.location}',
              type: AppNotificationType.match,
              itemId: created.id,
              read: false,
              createdAt: now,
            ).toCreateMap(),
          );
        }
      }

      if (matches.isNotEmpty) {
        final top = matches.first;
        final topNotifRef = _notifications.doc();
        batch.set(
          topNotifRef,
          AppNotificationModel(
            id: topNotifRef.id,
            userId: created.reporterId,
            title: 'AI match: ${top.confidencePercent}%',
            body:
                '${top.counterpartItem.title} · ${top.counterpartItem.location}',
            type: AppNotificationType.match,
            itemId: top.counterpartItem.id,
            read: false,
            createdAt: now,
          ).toCreateMap(),
        );
      }

      await batch.commit();
    } catch (_) {
      // Do not fail report creation if background matching/notifications fail.
    }
  }
}

import 'dart:async';

import 'package:kandit/features/items/domain/entities/app_notification.dart';
import 'package:kandit/features/items/domain/entities/item_claim.dart';
import 'package:kandit/features/items/domain/entities/item_match.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/domain/repositories/items_repository.dart';
import 'package:kandit/features/items/domain/services/item_match_calculator.dart';

class FakeItemsRepository implements ItemsRepository {
  FakeItemsRepository({
    List<LostFoundItem>? initialItems,
    List<ItemMatch>? initialMatches,
    List<AppNotification>? initialNotifications,
    this.nextError,
  })  : _items = List<LostFoundItem>.from(initialItems ?? sampleItems()),
        _matches = List<ItemMatch>.from(initialMatches ?? const []),
        _notifications =
            List<AppNotification>.from(initialNotifications ?? const []);

  final List<LostFoundItem> _items;
  final List<ItemClaim> _claims = [];
  final List<ItemMatch> _matches;
  final List<AppNotification> _notifications;
  Object? nextError;
  int _idCounter = 100;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  static List<LostFoundItem> sampleItems() {
    final now = DateTime.now();
    return [
      LostFoundItem(
        id: 'item-found-1',
        title: 'Black backpack',
        type: ItemReportType.found,
        category: ItemCategory.bags,
        location: 'Library',
        description: 'Black canvas backpack with a small orange keychain.',
        eventDate: now,
        status: ItemStatus.active,
        reporterId: 'u-priya',
        reporterName: 'Priya S.',
        createdAt: now,
        updatedAt: now,
      ),
      LostFoundItem(
        id: 'item-found-2',
        title: 'Blue bottle',
        type: ItemReportType.found,
        category: ItemCategory.more,
        location: 'Gym',
        description: 'Insulated matte blue water bottle near the fountain.',
        eventDate: now.subtract(const Duration(days: 2)),
        status: ItemStatus.active,
        reporterId: 'u-athletics',
        reporterName: 'Athletics Desk',
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(days: 2)),
      ),
      LostFoundItem(
        id: 'item-lost-1',
        title: 'Silver keys',
        type: ItemReportType.lost,
        category: ItemCategory.keys,
        location: 'Cafeteria',
        description: 'Set of three silver keys on a metal split ring.',
        eventDate: now,
        status: ItemStatus.active,
        reporterId: 'u-alex',
        reporterName: 'Alex Morgan',
        createdAt: now,
        updatedAt: now,
      ),
      LostFoundItem(
        id: 'item-lost-2',
        title: 'Laptop backpack',
        type: ItemReportType.lost,
        category: ItemCategory.bags,
        location: 'Lab 3',
        description: 'Dark laptop bag left near station 14.',
        eventDate: now,
        status: ItemStatus.active,
        reporterId: 'u-jordan',
        reporterName: 'Jordan Patel',
        createdAt: now,
        updatedAt: now,
      ),
    ];
  }

  List<LostFoundItem> get currentItems => List.unmodifiable(_items);

  @override
  Stream<List<LostFoundItem>> watchRecentItems({int limit = 40}) async* {
    if (nextError != null) throw nextError!;
    yield _activeItems(limit);
    await for (final _ in _changes.stream) {
      if (nextError != null) throw nextError!;
      yield _activeItems(limit);
    }
  }

  List<LostFoundItem> _activeItems(int limit) {
    return _items
        .where((i) => i.status != ItemStatus.resolved)
        .take(limit)
        .toList();
  }

  @override
  Stream<List<LostFoundItem>> watchUserItems(String userId) async* {
    yield _items.where((i) => i.reporterId == userId).toList();
    await for (final _ in _changes.stream) {
      yield _items.where((i) => i.reporterId == userId).toList();
    }
  }

  @override
  Future<LostFoundItem?> getItemById(String itemId) async {
    for (final item in _items) {
      if (item.id == itemId) return item;
    }
    return null;
  }

  @override
  Future<LostFoundItem> createItemReport(CreateItemReportParams params) async {
    if (nextError != null) throw nextError!;
    final now = DateTime.now();
    final created = LostFoundItem(
      id: 'item-${++_idCounter}',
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
      imageUrl: params.imageBytes != null
          ? 'https://example.com/item_$_idCounter.jpg'
          : null,
      imageLabels: params.imageLabels,
      status: ItemStatus.active,
      reporterId: params.reporterId,
      reporterName: params.reporterName,
      reporterEmail: params.reporterEmail,
      createdAt: now,
      updatedAt: now,
    );
    _items.insert(0, created);

    _notifications.insert(
      0,
      AppNotification(
        id: 'notif-${++_idCounter}',
        userId: params.reporterId,
        title: 'Report published',
        body: '${created.title} · ${created.location}',
        type: AppNotificationType.report,
        itemId: created.id,
        read: false,
        createdAt: now,
      ),
    );

    final matches = ItemMatchCalculator.findMatchesFor(created, _items);
    for (final m in matches) {
      _matches.insert(
        0,
        ItemMatch(
          id: '${created.id}_${m.counterpartItem.id}',
          userId: created.reporterId,
          sourceItemId: created.id,
          sourceItemTitle: created.title,
          matchedItemId: m.counterpartItem.id,
          matchedItemTitle: m.counterpartItem.title,
          matchedItemLocation: m.counterpartItem.location,
          matchedItemType: m.counterpartItem.type,
          matchedItemCategory: m.counterpartItem.category,
          matchedItemImageUrl: m.counterpartItem.imageUrl,
          confidencePercent: m.confidencePercent,
          subtitle:
              '${m.counterpartItem.title} at ${m.counterpartItem.location}',
          createdAt: now,
        ),
      );
    }

    _changes.add(null);
    return created;
  }

  @override
  Future<void> updateItemStatus({
    required String itemId,
    required ItemStatus status,
  }) async {
    final idx = _items.indexWhere((i) => i.id == itemId);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(
        status: status,
        updatedAt: DateTime.now(),
      );
      _changes.add(null);
    }
  }

  @override
  Future<void> deleteItem({required String itemId}) async {
    _items.removeWhere((i) => i.id == itemId);
    _changes.add(null);
  }

  @override
  Stream<List<ItemClaim>> watchClaimsForItem(
    String itemId, {
    required String ownerId,
  }) async* {
    yield _claims
        .where((c) => c.itemId == itemId && c.itemOwnerId == ownerId)
        .toList();
    await for (final _ in _changes.stream) {
      yield _claims
          .where((c) => c.itemId == itemId && c.itemOwnerId == ownerId)
          .toList();
    }
  }

  @override
  Future<void> submitClaim(SubmitClaimParams params) async {
    if (nextError != null) throw nextError!;
    final now = DateTime.now();
    _claims.insert(
      0,
      ItemClaim(
        id: 'claim-${++_idCounter}',
        itemId: params.item.id,
        itemTitle: params.item.title,
        itemOwnerId: params.item.reporterId,
        claimantId: params.claimantId,
        claimantName: params.claimantName,
        claimantEmail: params.claimantEmail,
        claimType: params.item.type == ItemReportType.found
            ? ClaimType.claimFoundItem
            : ClaimType.reportFoundForLost,
        verificationNote: params.verificationNote.trim(),
        contactInfo: params.contactInfo?.trim(),
        status: ClaimStatus.pending,
        createdAt: now,
      ),
    );
    final idx = _items.indexWhere((i) => i.id == params.item.id);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(
        claimCount: _items[idx].claimCount + 1,
        status: ItemStatus.claimed,
      );
    }
    _notifications.insert(
      0,
      AppNotification(
        id: 'notif-${++_idCounter}',
        userId: params.item.reporterId,
        title: 'New ownership claim',
        body: '${params.claimantName} responded to "${params.item.title}".',
        type: AppNotificationType.claim,
        itemId: params.item.id,
        read: false,
        createdAt: now,
      ),
    );
    _changes.add(null);
  }

  @override
  Future<void> respondToClaim({
    required String claimId,
    required String itemId,
    required String claimantId,
    required String itemTitle,
    required bool accept,
  }) async {
    final idx = _claims.indexWhere((c) => c.id == claimId);
    if (idx != -1) {
      final existing = _claims[idx];
      _claims[idx] = ItemClaim(
        id: existing.id,
        itemId: existing.itemId,
        itemTitle: existing.itemTitle,
        itemOwnerId: existing.itemOwnerId,
        claimantId: existing.claimantId,
        claimantName: existing.claimantName,
        claimantEmail: existing.claimantEmail,
        claimType: existing.claimType,
        verificationNote: existing.verificationNote,
        contactInfo: existing.contactInfo,
        status: accept ? ClaimStatus.accepted : ClaimStatus.declined,
        createdAt: existing.createdAt,
      );
    }
    await updateItemStatus(
      itemId: itemId,
      status: accept ? ItemStatus.resolved : ItemStatus.active,
    );
  }

  @override
  Stream<List<ItemMatch>> watchUserMatches(String userId) async* {
    yield _matches.where((m) => m.userId == userId && !m.dismissed).toList();
    await for (final _ in _changes.stream) {
      yield _matches.where((m) => m.userId == userId && !m.dismissed).toList();
    }
  }

  @override
  Future<void> dismissMatch(String matchId) async {
    _matches.removeWhere((m) => m.id == matchId);
    _changes.add(null);
  }

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) async* {
    yield _notifications.where((n) => n.userId == userId).toList();
    await for (final _ in _changes.stream) {
      yield _notifications.where((n) => n.userId == userId).toList();
    }
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx != -1) {
      final existing = _notifications[idx];
      _notifications[idx] = AppNotification(
        id: existing.id,
        userId: existing.userId,
        title: existing.title,
        body: existing.body,
        type: existing.type,
        itemId: existing.itemId,
        read: true,
        createdAt: existing.createdAt,
      );
      _changes.add(null);
    }
  }

  @override
  Future<void> markAllNotificationsRead(String userId) async {
    for (var i = 0; i < _notifications.length; i++) {
      final n = _notifications[i];
      if (n.userId == userId && !n.read) {
        _notifications[i] = AppNotification(
          id: n.id,
          userId: n.userId,
          title: n.title,
          body: n.body,
          type: n.type,
          itemId: n.itemId,
          read: true,
          createdAt: n.createdAt,
        );
      }
    }
    _changes.add(null);
  }

  void dispose() {
    _changes.close();
  }
}

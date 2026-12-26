import 'package:kandit/core/error/error_mapper.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/entities/item_claim.dart';
import '../../domain/entities/item_match.dart';
import '../../domain/entities/lost_found_item.dart';
import '../../domain/repositories/items_repository.dart';
import '../datasources/items_firestore_datasource.dart';

/// [ItemsRepository] backed by Cloud Firestore and Firebase Storage.
class ItemsRepositoryImpl implements ItemsRepository {
  const ItemsRepositoryImpl(this._dataSource);

  final ItemsFirestoreDataSource _dataSource;

  @override
  Stream<List<LostFoundItem>> watchRecentItems({int limit = 40}) {
    return _dataSource
        .watchRecentItems(limit: limit)
        .handleError((Object error) => throw mapToFailure(error));
  }

  @override
  Stream<List<LostFoundItem>> watchUserItems(String userId) {
    return _dataSource
        .watchUserItems(userId)
        .handleError((Object error) => throw mapToFailure(error));
  }

  @override
  Future<LostFoundItem?> getItemById(String itemId) async {
    try {
      return await _dataSource.getItemById(itemId);
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  @override
  Future<LostFoundItem> createItemReport(CreateItemReportParams params) async {
    try {
      return await _dataSource.createItemReport(params);
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  @override
  Future<void> updateItemStatus({
    required String itemId,
    required ItemStatus status,
  }) async {
    try {
      await _dataSource.updateItemStatus(itemId: itemId, status: status);
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  @override
  Future<void> deleteItem({required String itemId}) async {
    try {
      await _dataSource.deleteItem(itemId: itemId);
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  @override
  Stream<List<ItemClaim>> watchClaimsForItem(
    String itemId, {
    required String ownerId,
  }) {
    return _dataSource
        .watchClaimsForItem(itemId, ownerId: ownerId)
        .handleError((Object error) => throw mapToFailure(error));
  }

  @override
  Future<void> submitClaim(SubmitClaimParams params) async {
    try {
      await _dataSource.submitClaim(params);
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  @override
  Future<void> respondToClaim({
    required String claimId,
    required String itemId,
    required String claimantId,
    required String itemTitle,
    required bool accept,
  }) async {
    try {
      await _dataSource.respondToClaim(
        claimId: claimId,
        itemId: itemId,
        claimantId: claimantId,
        itemTitle: itemTitle,
        accept: accept,
      );
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  @override
  Stream<List<ItemMatch>> watchUserMatches(String userId) {
    return _dataSource
        .watchUserMatches(userId)
        .handleError((Object error) => throw mapToFailure(error));
  }

  @override
  Future<void> dismissMatch(String matchId) async {
    try {
      await _dataSource.dismissMatch(matchId);
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) {
    return _dataSource
        .watchNotifications(userId)
        .handleError((Object error) => throw mapToFailure(error));
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    try {
      await _dataSource.markNotificationRead(notificationId);
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  @override
  Future<void> markAllNotificationsRead(String userId) async {
    try {
      await _dataSource.markAllNotificationsRead(userId);
    } catch (error) {
      throw mapToFailure(error);
    }
  }
}

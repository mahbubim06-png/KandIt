import 'dart:typed_data';

import '../entities/app_notification.dart';
import '../entities/item_claim.dart';
import '../entities/item_match.dart';
import '../entities/lost_found_item.dart';

/// Input payload to publish a new Lost or Found report.
class CreateItemReportParams {
  const CreateItemReportParams({
    required this.title,
    required this.type,
    required this.category,
    required this.location,
    required this.description,
    required this.eventDate,
    required this.reporterId,
    required this.reporterName,
    this.reporterEmail,
    this.currentLocation,
    this.latitude,
    this.longitude,
    this.locationSource,
    this.imageBytes,
    this.imageFileName,
    this.imageLabels = const [],
  });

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
  final String reporterId;
  final String reporterName;
  final String? reporterEmail;
  final Uint8List? imageBytes;
  final String? imageFileName;
  final List<String> imageLabels;
}

/// Input payload to submit an ownership claim or found-item notice.
class SubmitClaimParams {
  const SubmitClaimParams({
    required this.item,
    required this.claimantId,
    required this.claimantName,
    required this.verificationNote,
    this.claimantEmail,
    this.contactInfo,
  });

  final LostFoundItem item;
  final String claimantId;
  final String claimantName;
  final String? claimantEmail;
  final String verificationNote;
  final String? contactInfo;
}

/// Contract for real-time Lost & Found items, Storage photos, claims,
/// smart matches, and notifications.
abstract interface class ItemsRepository {
  Stream<List<LostFoundItem>> watchRecentItems({int limit = 40});

  Stream<List<LostFoundItem>> watchUserItems(String userId);

  Future<LostFoundItem?> getItemById(String itemId);

  Future<LostFoundItem> createItemReport(CreateItemReportParams params);

  Future<void> updateItemStatus({
    required String itemId,
    required ItemStatus status,
  });

  Future<void> deleteItem({required String itemId});

  Stream<List<ItemClaim>> watchClaimsForItem(
    String itemId, {
    required String ownerId,
  });

  Future<void> submitClaim(SubmitClaimParams params);

  Future<void> respondToClaim({
    required String claimId,
    required String itemId,
    required String claimantId,
    required String itemTitle,
    required bool accept,
  });

  Stream<List<ItemMatch>> watchUserMatches(String userId);

  Future<void> dismissMatch(String matchId);

  Stream<List<AppNotification>> watchNotifications(String userId);

  Future<void> markNotificationRead(String notificationId);

  Future<void> markAllNotificationsRead(String userId);
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kandit/core/services/image_analysis_service.dart';
import 'package:kandit/core/services/image_picker_service.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/entities/item_claim.dart';
import '../../domain/entities/item_match.dart';
import '../../domain/entities/lost_found_item.dart';
import '../../domain/repositories/items_repository.dart';

/// Overridden in the composition root (`lib/app/di/app_providers.dart`) and tests.
final itemsRepositoryProvider = Provider<ItemsRepository>(
  (ref) => throw UnimplementedError(
    'itemsRepositoryProvider must be overridden in ProviderScope.',
  ),
);

final imagePickerServiceProvider = Provider<ImagePickerService>(
  (ref) => ImagePickerService(),
);

final imageAnalysisServiceProvider = Provider<ImageAnalysisService>(
  (ref) => const ImageAnalysisService(),
);

/// Live stream of recent active Lost & Found reports.
final recentItemsProvider =
    StreamProvider.autoDispose<List<LostFoundItem>>((ref) {
  return ref.watch(itemsRepositoryProvider).watchRecentItems();
});

/// Live stream of items reported by the signed-in user.
final userItemsProvider =
    StreamProvider.autoDispose<List<LostFoundItem>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(const <LostFoundItem>[]);
  return ref.watch(itemsRepositoryProvider).watchUserItems(userId);
});

/// Fetches a single item report by [id].
final itemByIdProvider =
    FutureProvider.autoDispose.family<LostFoundItem?, String>((ref, id) {
  return ref.watch(itemsRepositoryProvider).getItemById(id);
});

/// Live stream of claims/sightings submitted for an item owned by the current user.
final itemClaimsProvider =
    StreamProvider.autoDispose.family<List<ItemClaim>, String>((ref, itemId) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(const <ItemClaim>[]);
  return ref
      .watch(itemsRepositoryProvider)
      .watchClaimsForItem(itemId, ownerId: userId);
});

/// Live stream of persisted smart matches for the signed-in user.
final userMatchesProvider =
    StreamProvider.autoDispose<List<ItemMatch>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(const <ItemMatch>[]);
  return ref.watch(itemsRepositoryProvider).watchUserMatches(userId);
});

/// Live stream of notifications for the signed-in user.
final notificationsProvider =
    StreamProvider.autoDispose<List<AppNotification>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(const <AppNotification>[]);
  return ref.watch(itemsRepositoryProvider).watchNotifications(userId);
});

/// Unread notification badge count derived from [notificationsProvider].
final unreadNotificationCountProvider = Provider.autoDispose<int>((ref) {
  final notifications = ref.watch(notificationsProvider).asData?.value;
  if (notifications == null) return 0;
  return notifications.where((n) => !n.read).length;
});

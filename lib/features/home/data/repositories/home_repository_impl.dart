import 'dart:async';

import 'package:kandit/features/items/domain/entities/app_notification.dart';
import 'package:kandit/features/items/domain/entities/item_match.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/domain/repositories/items_repository.dart';

import '../../domain/entities/home_feed.dart';
import '../../domain/entities/home_item_summary.dart';
import '../../domain/repositories/home_repository.dart';

/// [HomeRepository] backed by live [ItemsRepository] Firestore streams.
///
/// Emits real reported items, AI match highlights, and unread notification
/// counts with no synthetic/dummy fallback records.
class HomeRepositoryImpl implements HomeRepository {
  const HomeRepositoryImpl(this._itemsRepository);

  final ItemsRepository _itemsRepository;

  @override
  Stream<HomeFeed> watchHomeFeed({String? userId}) {
    late final StreamController<HomeFeed> controller;
    StreamSubscription<List<LostFoundItem>>? itemsSub;
    StreamSubscription<List<ItemMatch>>? matchesSub;
    StreamSubscription<List<AppNotification>>? notifSub;

    final hasUser = userId != null && userId.isNotEmpty;
    List<LostFoundItem>? latestItems;
    var matchesReady = !hasUser;
    var notifReady = !hasUser;
    var latestMatches = const <ItemMatch>[];
    var latestNotifications = const <AppNotification>[];

    void emitIfReady() {
      final items = latestItems;
      if (items == null || !matchesReady || !notifReady || controller.isClosed) {
        return;
      }
      controller.add(
        _toHomeFeed(
          items: items,
          matches: latestMatches,
          notifications: latestNotifications,
        ),
      );
    }

    controller = StreamController<HomeFeed>(
      onListen: () {
        itemsSub = _itemsRepository.watchRecentItems(limit: 40).listen(
          (items) {
            latestItems = items;
            emitIfReady();
          },
          onError: (Object error, StackTrace stack) {
            if (!controller.isClosed) {
              controller.addError(error, stack);
            }
          },
        );

        if (hasUser) {
          matchesSub = _itemsRepository.watchUserMatches(userId).listen(
            (matches) {
              latestMatches = matches;
              matchesReady = true;
              emitIfReady();
            },
            onError: (_, _) {
              matchesReady = true;
              emitIfReady();
            },
          );
          notifSub = _itemsRepository.watchNotifications(userId).listen(
            (notifications) {
              latestNotifications = notifications;
              notifReady = true;
              emitIfReady();
            },
            onError: (_, _) {
              notifReady = true;
              emitIfReady();
            },
          );
        }
      },
      onCancel: () {
        itemsSub?.cancel();
        matchesSub?.cancel();
        notifSub?.cancel();
      },
    );

    return controller.stream;
  }

  @override
  Future<HomeFeed> getHomeFeed({String? userId}) async {
    return watchHomeFeed(userId: userId).first;
  }

  @override
  Future<HomeItemSummary?> getItemById(String id) async {
    final item = await _itemsRepository.getItemById(id);
    if (item == null) return null;
    return _toSummary(item);
  }

  static HomeFeed _toHomeFeed({
    required List<LostFoundItem> items,
    required List<ItemMatch> matches,
    required List<AppNotification> notifications,
  }) {
    final recentlyFound = items
        .where((i) => i.type == ItemReportType.found)
        .take(4)
        .map(_toSummary)
        .toList();
    final recentlyLost = items
        .where((i) => i.type == ItemReportType.lost)
        .take(4)
        .map(_toSummary)
        .toList();

    final topMatch = matches.isNotEmpty ? matches.first : null;
    final aiMatch = topMatch == null
        ? null
        : AiMatchHighlight(
            id: topMatch.id,
            matchedItemId: topMatch.matchedItemId,
            confidencePercent: topMatch.confidencePercent,
            title: 'AI match: ${topMatch.confidencePercent}%',
            subtitle: topMatch.subtitle,
          );

    final unreadCount = notifications.where((n) => !n.read).length;

    return HomeFeed(
      aiMatch: aiMatch,
      recentlyFound: recentlyFound,
      recentlyLost: recentlyLost,
      unreadNotificationCount: unreadCount,
      matchCount: matches.length,
    );
  }

  static HomeItemSummary _toSummary(LostFoundItem item) {
    return HomeItemSummary(
      id: item.id,
      title: item.title,
      location: item.location,
      type: item.type == ItemReportType.lost
          ? HomeItemType.lost
          : HomeItemType.found,
      category: item.category.label,
      timeAgoLabel: item.relativeDateLabel,
      imageUrl: item.imageUrl,
      reportedAt: item.createdAt,
      description: item.description,
      reporterName: item.reporterName,
      latitude: item.latitude,
      longitude: item.longitude,
    );
  }
}

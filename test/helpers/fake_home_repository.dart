import 'dart:async';

import 'package:kandit/features/home/domain/entities/home_feed.dart';
import 'package:kandit/features/home/domain/entities/home_item_summary.dart';
import 'package:kandit/features/home/domain/repositories/home_repository.dart';

class FakeHomeRepository implements HomeRepository {
  FakeHomeRepository({
    HomeFeed? initialFeed,
    this.nextError,
  }) : _currentFeed = initialFeed ?? sampleFeed();

  HomeFeed _currentFeed;
  Object? nextError;
  int getCalls = 0;

  final StreamController<HomeFeed> _controller =
      StreamController<HomeFeed>.broadcast();

  static HomeFeed sampleFeed() {
    return const HomeFeed(
      aiMatch: AiMatchHighlight(
        id: 'match-1',
        matchedItemId: 'item-found-1',
        confidencePercent: 92,
        title: 'AI match: 92%',
        subtitle: 'A backpack like yours was found',
      ),
      recentlyFound: [
        HomeItemSummary(
          id: 'item-found-1',
          title: 'Black backpack',
          location: 'Library',
          timeAgoLabel: 'Today',
          type: HomeItemType.found,
          category: 'Bags',
          description: 'Black canvas backpack with a small orange keychain.',
          reporterName: 'Priya S.',
        ),
        HomeItemSummary(
          id: 'item-found-2',
          title: 'Blue bottle',
          location: 'Gym',
          timeAgoLabel: '2 days ago',
          type: HomeItemType.found,
          category: 'More',
        ),
      ],
      recentlyLost: [
        HomeItemSummary(
          id: 'item-lost-1',
          title: 'Silver keys',
          location: 'Cafeteria',
          type: HomeItemType.lost,
          category: 'Keys',
        ),
        HomeItemSummary(
          id: 'item-lost-2',
          title: 'Laptop backpack',
          location: 'Lab 3',
          type: HomeItemType.lost,
          category: 'Bags',
        ),
      ],
      unreadNotificationCount: 1,
      matchCount: 1,
    );
  }

  @override
  Stream<HomeFeed> watchHomeFeed({String? userId}) async* {
    if (nextError != null) {
      throw nextError!;
    }
    yield _currentFeed;
    yield* _controller.stream;
  }

  @override
  Future<HomeFeed> getHomeFeed({String? userId}) async {
    getCalls++;
    if (nextError != null) {
      throw nextError!;
    }
    return _currentFeed;
  }

  @override
  Future<HomeItemSummary?> getItemById(String id) async {
    for (final item in [
      ..._currentFeed.recentlyFound,
      ..._currentFeed.recentlyLost,
    ]) {
      if (item.id == id) return item;
    }
    return null;
  }

  void emit(HomeFeed feed) {
    _currentFeed = feed;
    _controller.add(feed);
  }

  void dispose() {
    _controller.close();
  }
}

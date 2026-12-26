import '../entities/home_feed.dart';
import '../entities/home_item_summary.dart';

/// Contract for loading and observing Home Screen items and match highlights.
abstract interface class HomeRepository {
  /// Emits live updates for the Home feed (recently lost/found items and top AI match).
  Stream<HomeFeed> watchHomeFeed({String? userId});

  /// Fetches the latest Home feed once (used for pull-to-refresh).
  Future<HomeFeed> getHomeFeed({String? userId});

  /// Looks up an item summary by [id] for detail views.
  Future<HomeItemSummary?> getItemById(String id);
}

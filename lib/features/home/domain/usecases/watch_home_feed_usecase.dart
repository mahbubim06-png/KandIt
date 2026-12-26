import '../entities/home_feed.dart';
import '../repositories/home_repository.dart';

/// Streams live [HomeFeed] updates for the signed-in user.
class WatchHomeFeedUseCase {
  const WatchHomeFeedUseCase(this._repository);

  final HomeRepository _repository;

  Stream<HomeFeed> call({String? userId}) {
    return _repository.watchHomeFeed(userId: userId);
  }
}

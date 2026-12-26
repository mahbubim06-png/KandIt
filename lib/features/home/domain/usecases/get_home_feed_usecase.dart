import '../entities/home_feed.dart';
import '../repositories/home_repository.dart';

/// Fetches the latest [HomeFeed] snapshot on demand.
class GetHomeFeedUseCase {
  const GetHomeFeedUseCase(this._repository);

  final HomeRepository _repository;

  Future<HomeFeed> call({String? userId}) {
    return _repository.getHomeFeed(userId: userId);
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';

import '../../domain/entities/home_feed.dart';
import '../../domain/entities/home_item_summary.dart';
import '../../domain/repositories/home_repository.dart';
import '../../domain/usecases/get_home_feed_usecase.dart';
import '../../domain/usecases/watch_home_feed_usecase.dart';

/// Overridden in the composition root (`lib/app/di/app_providers.dart`) and tests.
final homeRepositoryProvider = Provider<HomeRepository>(
  (ref) => throw UnimplementedError(
    'homeRepositoryProvider must be overridden in ProviderScope.',
  ),
);

final watchHomeFeedUseCaseProvider = Provider<WatchHomeFeedUseCase>(
  (ref) => WatchHomeFeedUseCase(ref.watch(homeRepositoryProvider)),
);

final getHomeFeedUseCaseProvider = Provider<GetHomeFeedUseCase>(
  (ref) => GetHomeFeedUseCase(ref.watch(homeRepositoryProvider)),
);

/// Live stream of the Home Screen feed scoped to the signed-in user.
final homeFeedProvider = StreamProvider.autoDispose<HomeFeed>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  return ref.watch(watchHomeFeedUseCaseProvider)(userId: userId);
});

/// Fetches a single item summary by [id] for the Item Details screen.
final homeItemByIdProvider =
    FutureProvider.autoDispose.family<HomeItemSummary?, String>((ref, id) {
  return ref.watch(homeRepositoryProvider).getItemById(id);
});

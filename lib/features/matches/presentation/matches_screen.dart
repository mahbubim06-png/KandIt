import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:kandit/core/constants/app_routes.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/core/shared/widgets/kandit_empty_state.dart';
import 'package:kandit/core/shared/widgets/kandit_error_state.dart';
import 'package:kandit/core/shared/widgets/kandit_filter_chip.dart';
import 'package:kandit/core/shared/widgets/kandit_loading_view.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/features/items/domain/entities/item_match.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/domain/services/geo_distance.dart';
import 'package:kandit/features/items/domain/services/item_match_calculator.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/items/presentation/providers/location_providers.dart';

/// Matches tab matching Figma frame `1:24` ("Your matches") powered by
/// persisted Firestore matches plus real-time cross-item matching.
class MatchesScreen extends ConsumerStatefulWidget {
  const MatchesScreen({super.key});

  @override
  ConsumerState<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends ConsumerState<MatchesScreen> {
  static const List<String> _filters = ['Best match', 'Newest', 'Nearby'];
  String _selectedFilter = 'Best match';

  @override
  Widget build(BuildContext context) {
    final matchesAsync = ref.watch(userMatchesProvider);
    final userItemsAsync = ref.watch(userItemsProvider);
    final recentItemsAsync = ref.watch(recentItemsProvider);
    if (_selectedFilter == 'Nearby') {
      ref.watch(currentLocationProvider);
    }

    final isLoading = matchesAsync.isLoading && recentItemsAsync.isLoading;
    final error = matchesAsync.error ?? recentItemsAsync.error;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.screenTop,
            AppSpacing.screenHorizontal,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Your matches', style: AppTextStyles.h1),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _subtitleFor(userItemsAsync.asData?.value ?? const []),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              KanditFilterChipGroup<String>(
                items: _filters,
                selectedValue: _selectedFilter,
                labelBuilder: (value) => value,
                onSelected: (value) {
                  setState(() => _selectedFilter = value);
                  if (value == 'Nearby') {
                    final loc = ref.read(currentLocationProvider);
                    if (!loc.hasLocation && !loc.isLoading) {
                      ref
                          .read(currentLocationProvider.notifier)
                          .detectLocation();
                    }
                  }
                },
              ),
              const SizedBox(height: AppSpacing.base),
              Expanded(
                child: Builder(
                  builder: (context) {
                    if (isLoading) {
                      return const KanditLoadingView(
                        message: 'Finding matches...',
                      );
                    }
                    if (error != null) {
                      return KanditErrorState(
                        failure: error is Failure ? error : null,
                        message: error is Failure ? null : error.toString(),
                        onRetry: () {
                          ref.invalidate(userMatchesProvider);
                          ref.invalidate(recentItemsProvider);
                        },
                      );
                    }

                    final combined = _combineAndSort(
                      persisted: matchesAsync.asData?.value ?? const [],
                      userItems: userItemsAsync.asData?.value ?? const [],
                      pool: recentItemsAsync.asData?.value ?? const [],
                    );

                    if (combined.isEmpty) {
                      return KanditEmptyState(
                        title: 'No matches yet',
                        message: (userItemsAsync.asData?.value ?? const [])
                                .isEmpty
                            ? 'Submit a Lost or Found report so KandIt can match it automatically.'
                            : 'We are scanning new community reports for your items.',
                        actionLabel: 'Report an item',
                        onAction: () => context.go(AppRoutes.report),
                      );
                    }

                    return RefreshIndicator(
                      color: AppColors.darkGreen,
                      onRefresh: () async {
                        ref.invalidate(userMatchesProvider);
                        ref.invalidate(recentItemsProvider);
                        await ref.read(recentItemsProvider.future);
                      },
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                        itemCount: combined.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final entry = combined[index];
                          return _MatchCard(
                            match: entry.match,
                            canDismiss: entry.isPersisted,
                            onDismiss: entry.isPersisted
                                ? () => ref
                                    .read(itemsRepositoryProvider)
                                    .dismissMatch(entry.match.id)
                                : null,
                            onTap: () => context.push(
                              AppRoutes.itemDetailsPath(
                                entry.match.matchedItemId,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _subtitleFor(List<LostFoundItem> userItems) {
    final active =
        userItems.where((i) => i.status == ItemStatus.active).toList();
    if (active.isEmpty) {
      return 'Smart suggestions matched against your reports';
    }
    return 'Suggestions for your ${active.first.title.toLowerCase()}';
  }

  List<_DisplayMatch> _combineAndSort({
    required List<ItemMatch> persisted,
    required List<LostFoundItem> userItems,
    required List<LostFoundItem> pool,
  }) {
    final seenMatchedItemIds = <String>{};
    final entries = <_DisplayMatch>[];

    for (final m in persisted) {
      if (seenMatchedItemIds.add(m.matchedItemId)) {
        entries.add(_DisplayMatch(match: m, isPersisted: true));
      }
    }

    for (final userItem
        in userItems.where((i) => i.status == ItemStatus.active)) {
      final computed = ItemMatchCalculator.findMatchesFor(userItem, pool);
      for (final c in computed) {
        if (!seenMatchedItemIds.add(c.counterpartItem.id)) continue;
        final other = c.counterpartItem;
        entries.add(
          _DisplayMatch(
            isPersisted: false,
            match: ItemMatch(
              id: '${userItem.id}_${other.id}',
              userId: userItem.reporterId,
              sourceItemId: userItem.id,
              sourceItemTitle: userItem.title,
              matchedItemId: other.id,
              matchedItemTitle: other.title,
              matchedItemLocation: other.location,
              matchedItemType: other.type,
              matchedItemCategory: other.category,
              matchedItemImageUrl: other.imageUrl,
              confidencePercent: c.confidencePercent,
              subtitle: other.location,
              createdAt: other.createdAt,
            ),
          ),
        );
      }
    }

    switch (_selectedFilter) {
      case 'Newest':
        entries.sort(
          (a, b) => b.match.createdAt.compareTo(a.match.createdAt),
        );
      case 'Nearby':
        final userLocation = ref.read(currentLocationProvider).point;
        final itemById = {for (final item in pool) item.id: item};
        final userLocations = userItems
            .expand((u) => ItemMatchCalculator.extractTokens(u.location))
            .toSet();
        entries.sort((a, b) {
          if (userLocation != null) {
            final itemA = itemById[a.match.matchedItemId];
            final itemB = itemById[b.match.matchedItemId];
            final distA = (itemA != null && itemA.hasCoordinates)
                ? GeoDistance.calculateKm(
                    userLocation.latitude,
                    userLocation.longitude,
                    itemA.latitude!,
                    itemA.longitude!,
                  )
                : double.infinity;
            final distB = (itemB != null && itemB.hasCoordinates)
                ? GeoDistance.calculateKm(
                    userLocation.latitude,
                    userLocation.longitude,
                    itemB.latitude!,
                    itemB.longitude!,
                  )
                : double.infinity;
            if (distA != distB) return distA.compareTo(distB);
          }
          final aLoc = ItemMatchCalculator.extractTokens(
            a.match.matchedItemLocation,
          ).intersection(userLocations).length;
          final bLoc = ItemMatchCalculator.extractTokens(
            b.match.matchedItemLocation,
          ).intersection(userLocations).length;
          final locCmp = bLoc.compareTo(aLoc);
          if (locCmp != 0) return locCmp;
          return b.match.confidencePercent
              .compareTo(a.match.confidencePercent);
        });
      default:
        entries.sort(
          (a, b) => b.match.confidencePercent
              .compareTo(a.match.confidencePercent),
        );
    }

    return entries;
  }
}

class _DisplayMatch {
  const _DisplayMatch({required this.match, required this.isPersisted});

  final ItemMatch match;
  final bool isPersisted;
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.match,
    required this.canDismiss,
    required this.onTap,
    this.onDismiss,
  });

  final ItemMatch match;
  final bool canDismiss;
  final VoidCallback onTap;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.card,
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.card,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: AppRadii.mdRadius,
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: match.matchedItemImageUrl != null &&
                          match.matchedItemImageUrl!.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: match.matchedItemImageUrl!,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => _fallbackThumb(),
                        )
                      : _fallbackThumb(),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      match.matchedItemTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      match.cardSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${match.confidencePercent}% match',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.accentBrown,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (canDismiss && onDismiss != null)
                IconButton(
                  tooltip: 'Dismiss match',
                  onPressed: onDismiss,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallbackThumb() {
    return ColoredBox(
      color: AppColors.cream,
      child: Center(
        child: SvgPicture.asset(
          match.matchedItemCategory.iconAsset,
          width: 28,
          height: 28,
        ),
      ),
    );
  }
}

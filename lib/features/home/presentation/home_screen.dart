import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kandit/core/constants/app_routes.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/core/shared/widgets/kandit_empty_state.dart';
import 'package:kandit/core/shared/widgets/kandit_error_state.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/reports/presentation/providers/report_providers.dart';
import 'package:kandit/features/search/presentation/providers/search_providers.dart';

import '../domain/entities/home_feed.dart';
import '../domain/entities/home_item_summary.dart';
import 'providers/home_providers.dart';
import 'widgets/home_categories_row.dart';
import 'widgets/home_header.dart';
import 'widgets/home_hero_actions.dart';
import 'widgets/home_highlight_card.dart';
import 'widgets/home_item_section.dart';
import 'widgets/home_loading_skeleton.dart';

/// Phase 3 User Home Screen matching Figma frame `1:10` ("Home").
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(authStateChangesProvider).asData?.value ??
        ref.read(authRepositoryProvider).currentUser;
    final feedAsync = ref.watch(homeFeedProvider);

    final greetingName = _firstNameOf(authUser?.displayName);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: feedAsync.when(
          loading: () => const HomeLoadingSkeleton(),
          error: (error, _) => KanditErrorState(
            failure: error is Failure ? error : null,
            message: error is Failure ? null : error.toString(),
            onRetry: () => ref.invalidate(homeFeedProvider),
          ),
          data: (feed) => _HomeBody(
            greetingName: greetingName,
            feed: feed,
          ),
        ),
      ),
    );
  }

  static String _firstNameOf(String? displayName) {
    final trimmed = displayName?.trim() ?? '';
    if (trimmed.isEmpty) return 'there';
    return trimmed.split(RegExp(r'\s+')).first;
  }
}

class _HomeBody extends ConsumerWidget {
  const _HomeBody({
    required this.greetingName,
    required this.feed,
  });

  final String greetingName;
  final HomeFeed feed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      color: AppColors.darkGreen,
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        ref.invalidate(recentItemsProvider);
        ref.invalidate(userMatchesProvider);
        ref.invalidate(notificationsProvider);
        await ref.read(homeFeedProvider.future);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.screenTop,
          AppSpacing.screenHorizontal,
          18,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HomeHeader(
              greetingName: greetingName,
              unreadCount: feed.unreadNotificationCount,
              onNotificationsTap: () => context.push(AppRoutes.notifications),
            ),
            const SizedBox(height: 14),
            const HomeHeroBanner(),
            const SizedBox(height: 14),
            HomeSearchEntry(
              onTap: () {
                ref.read(searchFilterProvider.notifier).reset();
                context.go(AppRoutes.search);
              },
            ),
            const SizedBox(height: 14),
            HomeQuickActions(
              onLostTap: () {
                ref
                    .read(reportModeProvider.notifier)
                    .setMode(HomeItemType.lost);
                context.go(AppRoutes.report);
              },
              onFoundTap: () {
                ref
                    .read(reportModeProvider.notifier)
                    .setMode(HomeItemType.found);
                context.go(AppRoutes.report);
              },
            ),
            const SizedBox(height: 14),
            HomeCategoriesRow(
              onCategoryTap: (category) {
                final chip = category == HomeCategory.more
                    ? 'All'
                    : category.label;
                ref.read(searchFilterProvider.notifier).selectChip(chip);
                context.go(AppRoutes.search);
              },
            ),
            if (feed.aiMatch != null) ...[
              const SizedBox(height: 14),
              HomeHighlightCard(
                title: feed.aiMatch!.title,
                subtitle: feed.aiMatch!.subtitle,
                iconAsset: 'assets/icons/spark.svg',
                backgroundColor: AppColors.secondarySurface,
                onTap: () => context.go(AppRoutes.matches),
              ),
            ],
            const SizedBox(height: 14),
            HomeHighlightCard(
              title: 'Nearby items',
              subtitle: 'Find lost & found reports around your location',
              iconAsset: 'assets/icons/pin.svg',
              backgroundColor: AppColors.cream,
              onTap: () => context.push(AppRoutes.nearbyItems),
            ),
            if (feed.recentlyFound.isNotEmpty) ...[
              const SizedBox(height: 14),
              HomeItemSection(
                title: 'Recently found',
                items: feed.recentlyFound,
                onItemTap: (item) => context.push(
                  AppRoutes.itemDetailsPath(item.id),
                  extra: item,
                ),
                onSeeAllTap: () {
                  ref.read(searchFilterProvider.notifier).selectChip('Found');
                  context.go(AppRoutes.search);
                },
              ),
            ],
            if (feed.recentlyLost.isNotEmpty) ...[
              const SizedBox(height: 14),
              HomeItemSection(
                title: 'Recently lost',
                items: feed.recentlyLost,
                onItemTap: (item) => context.push(
                  AppRoutes.itemDetailsPath(item.id),
                  extra: item,
                ),
                onSeeAllTap: () {
                  ref.read(searchFilterProvider.notifier).selectChip('Lost');
                  context.go(AppRoutes.search);
                },
              ),
            ],
            if (feed.recentlyFound.isEmpty && feed.recentlyLost.isEmpty) ...[
              const SizedBox(height: 14),
              KanditEmptyState(
                title: 'No recent reports yet',
                message:
                    'Be the first in your community to report a lost or found item.',
                actionLabel: 'Report an item',
                onAction: () => context.go(AppRoutes.report),
              ),
            ],
            const SizedBox(height: 14),
            HomeHighlightCard(
              title: 'Ask KandIt Assistant',
              subtitle: 'Get help finding your item',
              iconAsset: 'assets/icons/chat.svg',
              backgroundColor: AppColors.cream,
              onTap: () => context.push(AppRoutes.assistant),
            ),
          ],
        ),
      ),
    );
  }
}

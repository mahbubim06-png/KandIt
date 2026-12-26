import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:kandit/core/constants/app_routes.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/core/shared/widgets/kandit_app_bar.dart';
import 'package:kandit/core/shared/widgets/kandit_empty_state.dart';
import 'package:kandit/core/shared/widgets/kandit_error_state.dart';
import 'package:kandit/core/shared/widgets/kandit_filter_chip.dart';
import 'package:kandit/core/shared/widgets/kandit_loading_view.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';

/// My Reports list screen matching Figma frame `1:28`.
class MyReportsScreen extends ConsumerStatefulWidget {
  const MyReportsScreen({super.key});

  @override
  ConsumerState<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends ConsumerState<MyReportsScreen> {
  static const List<String> _filters = ['All', 'Active', 'Resolved'];
  String _selectedFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(userItemsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const KanditAppBar(title: 'My reports', showBackButton: true),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.sm,
            AppSpacing.screenHorizontal,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KanditFilterChipGroup<String>(
                items: _filters,
                selectedValue: _selectedFilter,
                labelBuilder: (value) => value,
                onSelected: (value) => setState(() => _selectedFilter = value),
              ),
              const SizedBox(height: AppSpacing.base),
              Expanded(
                child: itemsAsync.when(
                  loading: () =>
                      const KanditLoadingView(message: 'Loading your reports...'),
                  error: (error, _) => KanditErrorState(
                    failure: error is Failure ? error : null,
                    message: error is Failure ? null : error.toString(),
                    onRetry: () => ref.invalidate(userItemsProvider),
                  ),
                  data: (items) {
                    final filtered = items.where((item) {
                      return switch (_selectedFilter) {
                        'Active' => item.status != ItemStatus.resolved,
                        'Resolved' => item.status == ItemStatus.resolved,
                        _ => true,
                      };
                    }).toList();

                    if (filtered.isEmpty) {
                      return KanditEmptyState(
                        title: items.isEmpty
                            ? 'No submitted reports yet'
                            : 'No $_selectedFilter reports',
                        message: items.isEmpty
                            ? 'Your lost and found reports will appear here once submitted.'
                            : 'Switch filters above to see your other reports.',
                        actionLabel:
                            items.isEmpty ? 'Create a report' : 'Show all',
                        onAction: () {
                          if (items.isEmpty) {
                            context.go(AppRoutes.report);
                          } else {
                            setState(() => _selectedFilter = 'All');
                          }
                        },
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return _MyReportCard(
                          item: item,
                          onTap: () => context.push(
                            AppRoutes.itemDetailsPath(item.id),
                          ),
                        );
                      },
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
}

class _MyReportCard extends StatelessWidget {
  const _MyReportCard({required this.item, required this.onTap});

  final LostFoundItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isResolved = item.status == ItemStatus.resolved;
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
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: AppRadii.mdRadius,
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: item.imageUrl!,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => _fallback(),
                        )
                      : _fallback(),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${item.typeLabel} · ${item.homeSubtitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      isResolved
                          ? 'Resolved'
                          : item.claimCount > 0
                              ? '${item.claimCount} claim(s) pending'
                              : 'Active',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: isResolved
                            ? AppColors.darkGreen
                            : AppColors.accentBrown,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallback() {
    return ColoredBox(
      color: AppColors.cream,
      child: Center(
        child: SvgPicture.asset(item.category.iconAsset, width: 28, height: 28),
      ),
    );
  }
}

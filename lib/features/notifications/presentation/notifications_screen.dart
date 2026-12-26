import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:kandit/core/constants/app_routes.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/core/shared/widgets/kandit_app_bar.dart';
import 'package:kandit/core/shared/widgets/kandit_empty_state.dart';
import 'package:kandit/core/shared/widgets/kandit_error_state.dart';
import 'package:kandit/core/shared/widgets/kandit_loading_view.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/items/domain/entities/app_notification.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';

/// Real-time Notifications screen matching Figma frame `1:26`.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final user = ref.watch(authStateChangesProvider).asData?.value ??
        ref.read(authRepositoryProvider).currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: KanditAppBar(
        title: 'Notifications',
        showBackButton: true,
        actions: [
          if (unreadCount > 0 && user != null)
            TextButton(
              onPressed: () => ref
                  .read(itemsRepositoryProvider)
                  .markAllNotificationsRead(user.uid),
              child: Text(
                'Mark all read',
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.accentBrown,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: notificationsAsync.when(
          loading: () =>
              const KanditLoadingView(message: 'Loading notifications...'),
          error: (error, _) => KanditErrorState(
            failure: error is Failure ? error : null,
            message: error is Failure ? null : error.toString(),
            onRetry: () => ref.invalidate(notificationsProvider),
          ),
          data: (notifications) {
            if (notifications.isEmpty) {
              return const KanditEmptyState(
                title: 'All caught up',
                message:
                    'Match alerts, claim updates, and report confirmations will appear here.',
                icon: Icons.notifications_none_rounded,
              );
            }

            return ListView.separated(
              padding: AppSpacing.screenPadding,
              itemCount: notifications.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                final item = notifications[index];
                final timeLabel =
                    LostFoundItem.formatRelativeDate(item.createdAt);
                return Material(
                  color: item.read
                      ? AppColors.surface
                      : AppColors.secondarySurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadii.card,
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: InkWell(
                    borderRadius: AppRadii.card,
                    onTap: () async {
                      if (!item.read) {
                        await ref
                            .read(itemsRepositoryProvider)
                            .markNotificationRead(item.id);
                      }
                      if (context.mounted &&
                          item.itemId != null &&
                          item.itemId!.isNotEmpty) {
                        context.push(AppRoutes.itemDetailsPath(item.itemId!));
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            padding: const EdgeInsets.all(11),
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: AppRadii.mdRadius,
                            ),
                            child: SvgPicture.asset(
                              _iconFor(item.type),
                              width: 22,
                              height: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.labelLarge,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${item.body} · $timeLabel',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  static String _iconFor(AppNotificationType type) {
    switch (type) {
      case AppNotificationType.match:
        return 'assets/icons/spark.svg';
      case AppNotificationType.claim:
        return 'assets/icons/bell.svg';
      case AppNotificationType.report:
        return 'assets/icons/doc.svg';
    }
  }
}

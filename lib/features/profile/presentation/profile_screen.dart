import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kandit/core/constants/app_routes.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/core/shared/widgets/kandit_loading_view.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/profile/presentation/widgets/profile_avatar.dart';

/// Profile tab displaying a summary card with avatar, name, and email that
/// opens [EditProfileScreen] on tap, plus Account, Support & Legal, and Logout.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.dialog),
        title: const Text('Log out of KandIt?', style: AppTextStyles.h3),
        content: Text(
          'You will need to sign in again to manage reports and receive updates.',
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Log out',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await ref.read(authControllerProvider.notifier).signOut();
    if (mounted) {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authAsync = ref.watch(authStateChangesProvider);
    final authAction = ref.watch(authControllerProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final myItemsCount = ref.watch(userItemsProvider).asData?.value.length ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: authAsync.when(
          skipLoadingOnReload: true,
          loading: () => const KanditLoadingView(message: 'Loading profile...'),
          error: (error, _) => Center(child: Text(error.toString())),
          data: (user) {
            final current = user ?? ref.read(authRepositoryProvider).currentUser;
            final rawName = current?.displayName.trim() ?? '';
            final visibleName =
                rawName.isEmpty ? 'Community member' : rawName;

            return SingleChildScrollView(
              padding: AppSpacing.screenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Profile', style: AppTextStyles.h1),
                  const SizedBox(height: AppSpacing.base),
                  Material(
                    color: AppColors.secondarySurface,
                    borderRadius: AppRadii.card,
                    child: InkWell(
                      borderRadius: AppRadii.card,
                      onTap: authAction.isLoading
                          ? null
                          : () => context.push(AppRoutes.editProfile),
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          borderRadius: AppRadii.card,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            ProfileAvatar(photoUrl: current?.photoUrl),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    visibleName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.h3,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    current?.email ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 22,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Text('Account', style: AppTextStyles.h3),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadii.card,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _AccountTile(
                          icon: Icons.description_outlined,
                          title: 'My reports',
                          trailingText:
                              myItemsCount > 0 ? '$myItemsCount' : null,
                          onTap: () => context.push(AppRoutes.myReports),
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        _AccountTile(
                          icon: Icons.notifications_none_rounded,
                          title: 'Notifications',
                          trailingText:
                              unreadCount > 0 ? '$unreadCount' : null,
                          onTap: () => context.push(AppRoutes.notifications),
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        _AccountTile(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: 'AI assistant',
                          onTap: () => context.push(AppRoutes.assistant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Text('Support & Legal', style: AppTextStyles.h3),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadii.card,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _AccountTile(
                          icon: Icons.help_outline_rounded,
                          title: 'Help & Feedback',
                          onTap: () => context.push(AppRoutes.helpFeedback),
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        _AccountTile(
                          icon: Icons.article_outlined,
                          title: 'Terms & Conditions',
                          onTap: () => context.push(AppRoutes.terms),
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        _AccountTile(
                          icon: Icons.privacy_tip_outlined,
                          title: 'Privacy Policy',
                          onTap: () => context.push(AppRoutes.privacy),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.base),
                  KanditButton.outlined(
                    label: 'Log out',
                    isLoading: authAction.isLoading,
                    leadingIcon: const Icon(
                      Icons.lock_outline_rounded,
                      color: AppColors.accentBrown,
                    ),
                    onPressed: authAction.isLoading ? null : _confirmLogout,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingText,
  });

  final IconData icon;
  final String title;
  final String? trailingText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.base,
          vertical: 14,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.darkGreen),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(title, style: AppTextStyles.labelLarge)),
            if (trailingText != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: const BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: AppRadii.pillRadius,
                ),
                child: Text(
                  trailingText!,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.accentBrown,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

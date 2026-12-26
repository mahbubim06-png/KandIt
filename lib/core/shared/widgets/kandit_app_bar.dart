import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Top header bar styled with KandIt's warm cream background and crisp
/// bordered back button.
class KanditAppBar extends StatelessWidget implements PreferredSizeWidget {
  const KanditAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.showBackButton = false,
    this.onBack,
    this.leading,
    this.actions,
    this.centerTitle = false,
    this.showDivider = false,
  });

  final String title;
  final String? subtitle;
  final bool showBackButton;
  final VoidCallback? onBack;
  final Widget? leading;
  final List<Widget>? actions;
  final bool centerTitle;
  final bool showDivider;

  @override
  Size get preferredSize =>
      Size.fromHeight(AppSpacing.appBarHeight + (showDivider ? 1 : 0));

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    Widget? resolvedLeading = leading;
    if (resolvedLeading == null && (showBackButton || canPop)) {
      resolvedLeading = Padding(
        padding: const EdgeInsets.only(left: AppSpacing.md),
        child: Center(
          child: _BackIconButton(
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          ),
        ),
      );
    }

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: centerTitle,
      toolbarHeight: AppSpacing.appBarHeight,
      leadingWidth: resolvedLeading != null ? 56 : null,
      leading: resolvedLeading,
      titleSpacing: resolvedLeading == null ? AppSpacing.lg : AppSpacing.sm,
      title: subtitle == null
          ? Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.h3,
            )
          : Column(
              crossAxisAlignment: centerTitle
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.h3,
                ),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
      actions: actions == null
          ? null
          : [
              ...actions!,
              const SizedBox(width: AppSpacing.sm),
            ],
      bottom: showDivider
          ? const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1, color: AppColors.border),
            )
          : null,
    );
  }
}

class _BackIconButton extends StatelessWidget {
  const _BackIconButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadii.mdRadius,
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: AppRadii.mdRadius,
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Tooltip(
            message: 'Back',
            child: Icon(
              Icons.arrow_back_rounded,
              size: 20,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

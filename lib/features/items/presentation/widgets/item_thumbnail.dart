import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kandit/core/shared/widgets/kandit_loading_view.dart';
import 'package:kandit/core/theme/app_colors.dart';

/// Shared item thumbnail showing the uploaded Firebase photo or category SVG.
class ItemThumbnail extends StatelessWidget {
  const ItemThumbnail({
    super.key,
    required this.iconAsset,
    this.imageUrl,
  });

  final String? imageUrl;
  final String iconAsset;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    if (url != null && url.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (_, _) => const KanditSkeletonBox(height: 68),
        errorWidget: (_, _, _) => _fallback(),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    return ColoredBox(
      color: AppColors.cream,
      child: Center(
        child: SvgPicture.asset(iconAsset, width: 28, height: 28),
      ),
    );
  }
}

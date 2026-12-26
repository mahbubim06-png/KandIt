import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:kandit/core/theme/app_colors.dart';

/// Circular user avatar supporting local pending bytes, remote network URL,
/// and a consistent KandIt fallback icon.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    this.photoBytes,
    this.photoUrl,
    this.size = 56,
  });

  final Uint8List? photoBytes;
  final String? photoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallbackIcon = Icon(
      Icons.person_outline_rounded,
      color: AppColors.darkGreen,
      size: size * 0.5,
    );

    Widget child = fallbackIcon;
    if (photoBytes != null) {
      child = Image.memory(photoBytes!, fit: BoxFit.cover);
    } else if (photoUrl != null && photoUrl!.isNotEmpty) {
      child = CachedNetworkImage(
        imageUrl: photoUrl!,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => fallbackIcon,
      );
    }

    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: AppColors.surface,
        child: child,
      ),
    );
  }
}

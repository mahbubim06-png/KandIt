import 'package:flutter/material.dart';
import 'package:kandit/core/shared/widgets/kandit_loading_view.dart';
import 'package:kandit/core/theme/app_spacing.dart';

/// Warm cream skeleton layout shown while the Home Screen feed loads.
class HomeLoadingSkeleton extends StatelessWidget {
  const HomeLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.screenTop,
        AppSpacing.screenHorizontal,
        18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: const [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KanditSkeletonBox(width: 56, height: 14),
                    SizedBox(height: 6),
                    KanditSkeletonBox(width: 150, height: 32),
                  ],
                ),
              ),
              KanditSkeletonBox(width: 50, height: 50),
            ],
          ),
          const SizedBox(height: 14),
          const KanditSkeletonBox(height: 84),
          const SizedBox(height: 14),
          const KanditSkeletonBox(height: 52),
          const SizedBox(height: 14),
          Row(
            children: const [
              Expanded(child: KanditSkeletonBox(height: 52)),
              SizedBox(width: AppSpacing.sm),
              Expanded(child: KanditSkeletonBox(height: 52)),
            ],
          ),
          const SizedBox(height: 14),
          const KanditSkeletonBox(height: 102),
          const SizedBox(height: 14),
          const KanditSkeletonBox(height: 68),
          const SizedBox(height: 14),
          Row(
            children: const [
              Expanded(child: KanditSkeletonBox(height: 176)),
              SizedBox(width: 10),
              Expanded(child: KanditSkeletonBox(height: 176)),
            ],
          ),
        ],
      ),
    );
  }
}

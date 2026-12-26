import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kandit/core/constants/app_routes.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/core/shared/widgets/kandit_banner.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/core/shared/widgets/kandit_empty_state.dart';
import 'package:kandit/core/shared/widgets/kandit_error_state.dart';
import 'package:kandit/core/shared/widgets/kandit_filter_chip.dart';
import 'package:kandit/core/shared/widgets/kandit_loading_view.dart';
import 'package:kandit/core/shared/widgets/kandit_text_field.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/features/home/domain/entities/home_item_summary.dart';
import 'package:kandit/features/home/presentation/widgets/home_item_section.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';

import 'providers/search_providers.dart';

/// Discover / Search tab matching Figma frame `1:12`.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  static const List<String> _chips = [
    'All',
    'Lost',
    'Found',
    'Bags',
    'Keys',
    'Phones',
    'IDs',
    'More',
  ];

  final TextEditingController _controller = TextEditingController();
  bool _analyzingPhoto = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _searchByPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.bottomSheet),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    setState(() => _analyzingPhoto = true);
    try {
      final picked = await ref.read(imagePickerServiceProvider).pickImage(source);
      if (picked == null || !mounted) return;
      final analysis = await ref.read(imageAnalysisServiceProvider).analyzeImage(
            bytes: picked.bytes,
            fileName: picked.fileName,
          );
      if (!mounted) return;
      ref.read(searchFilterProvider.notifier).applyVisualAnalysis(analysis);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not read the selected photo. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _analyzingPhoto = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(searchFilterProvider);
    final resultsAsync = ref.watch(searchResultsProvider);

    if (_controller.text != filter.query) {
      _controller.value = TextEditingValue(
        text: filter.query,
        selection: TextSelection.collapsed(offset: filter.query.length),
      );
    }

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
              const Text('Discover', style: AppTextStyles.h1),
              const SizedBox(height: AppSpacing.md),
              KanditSearchField(
                controller: _controller,
                hintText: 'Backpack, keys, bottle...',
                onChanged: (value) =>
                    ref.read(searchFilterProvider.notifier).setQuery(value),
                onClear: () =>
                    ref.read(searchFilterProvider.notifier).setQuery(''),
              ),
              const SizedBox(height: AppSpacing.md),
              KanditFilterChipGroup<String>(
                items: _chips,
                selectedValue: filter.selectedChip,
                labelBuilder: (chip) => chip,
                onSelected: (chip) =>
                    ref.read(searchFilterProvider.notifier).selectChip(chip),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: KanditButton(
                      label: _analyzingPhoto
                          ? 'Analyzing photo...'
                          : 'Search by photo',
                      variant: KanditButtonVariant.secondary,
                      size: KanditButtonSize.compact,
                      isLoading: _analyzingPhoto,
                      leadingIcon: SvgPicture.asset(
                        'assets/icons/camera_dark.svg',
                        width: 18,
                        height: 18,
                      ),
                      onPressed: _analyzingPhoto ? null : _searchByPhoto,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  KanditButton.outlined(
                    label: 'Nearby',
                    size: KanditButtonSize.compact,
                    isExpanded: false,
                    leadingIcon: const Icon(
                      Icons.near_me_outlined,
                      size: 18,
                      color: AppColors.darkGreen,
                    ),
                    onPressed: () => context.push(AppRoutes.nearbyItems),
                  ),
                ],
              ),
              if (filter.hasVisualFilter && filter.visualSummary != null) ...[
                const SizedBox(height: AppSpacing.sm),
                KanditBanner(
                  tone: KanditBannerTone.info,
                  title: 'Photo filter active',
                  message: filter.visualSummary!,
                  onDismiss: () => ref
                      .read(searchFilterProvider.notifier)
                      .clearVisualFilter(),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: resultsAsync.when(
                  loading: () =>
                      const KanditLoadingView(message: 'Loading items...'),
                  error: (error, _) => KanditErrorState(
                    failure: error is Failure ? error : null,
                    message: error is Failure ? null : error.toString(),
                    onRetry: () => ref.invalidate(recentItemsProvider),
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return KanditEmptyState(
                        title: 'No matching items',
                        message: filter.query.isNotEmpty ||
                                filter.selectedChip != 'All' ||
                                filter.hasVisualFilter
                            ? 'Try another keyword or clear your filters.'
                            : 'No items have been reported yet.',
                        actionLabel: filter.query.isNotEmpty ||
                                filter.selectedChip != 'All' ||
                                filter.hasVisualFilter
                            ? 'Clear filters'
                            : 'Report an item',
                        onAction: () {
                          if (filter.query.isNotEmpty ||
                              filter.selectedChip != 'All' ||
                              filter.hasVisualFilter) {
                            ref.read(searchFilterProvider.notifier).reset();
                          } else {
                            context.go(AppRoutes.report);
                          }
                        },
                      );
                    }
                    return RefreshIndicator(
                      color: AppColors.darkGreen,
                      onRefresh: () async {
                        ref.invalidate(recentItemsProvider);
                        await ref.read(recentItemsProvider.future);
                      },
                      child: GridView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 176,
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final typeLabel = item.type == HomeItemType.found
                              ? 'Found'
                              : 'Lost';
                          return HomePhotoTile(
                            item: item,
                            subtitleOverride: '$typeLabel · ${item.location}',
                            onTap: () => context.push(
                              AppRoutes.itemDetailsPath(item.id),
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
}

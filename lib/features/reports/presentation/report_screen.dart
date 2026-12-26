import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:kandit/core/constants/app_routes.dart';
import 'package:kandit/core/shared/widgets/kandit_banner.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/core/shared/widgets/kandit_text_field.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/core/utils/validators.dart';
import 'package:kandit/features/home/domain/entities/home_item_summary.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/domain/services/geo_distance.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/items/presentation/providers/location_providers.dart';
import 'package:kandit/features/reports/presentation/location_picker_screen.dart';

import 'providers/report_providers.dart';

/// Report Lost / Found tab matching Figma frames `1:14`, `1:16`, and `1:22`.
class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();

  ItemCategory? _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  bool _datePicked = false;

  bool _attemptedAutoDetect = false;
  bool _locationEditedManually = false;
  double? _latitude;
  double? _longitude;
  String? _locationSource;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Only auto-detect GPS when the Report tab itself becomes active, never at
    // app launch while sitting in an inactive IndexedStack branch.
    if (!_attemptedAutoDetect && TickerMode.of(context)) {
      _attemptedAutoDetect = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _detectCurrentLocation(silentIfEmpty: true);
        }
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _detectCurrentLocation({bool silentIfEmpty = false}) async {
    final point = await ref
        .read(currentLocationProvider.notifier)
        .detectLocation(forceRefresh: !silentIfEmpty);
    if (!mounted || point == null) return;

    setState(() {
      _latitude = point.latitude;
      _longitude = point.longitude;
      _locationSource = 'gps';
      if (!_locationEditedManually && _locationController.text.trim().isEmpty) {
        _locationController.text = point.displayLabel;
      } else if (!silentIfEmpty) {
        _locationEditedManually = false;
        _locationController.text = point.displayLabel;
      }
    });
  }

  Future<void> _openLocationPicker() async {
    final picked = await context.push<PickedLocationResult>(
      AppRoutes.locationPicker,
      extra: <String, Object?>{
        'latitude': _latitude,
        'longitude': _longitude,
        'label': _locationController.text.trim(),
      },
    );
    if (!mounted || picked == null) return;

    setState(() {
      _locationEditedManually = true;
      _locationController.text = picked.label;
      _latitude = picked.latitude;
      _longitude = picked.longitude;
      _locationSource = picked.isAutoDetected ? 'gps' : 'manual';
    });
  }

  void _clearPinnedCoordinates() {
    setState(() {
      _latitude = null;
      _longitude = null;
      _locationSource = null;
    });
  }

  Future<void> _pickAndAnalyzePhoto() async {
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

    try {
      final picked = await ref.read(imagePickerServiceProvider).pickImage(source);
      if (picked == null || !mounted) return;
      final analysis = await ref
          .read(reportControllerProvider.notifier)
          .attachAndAnalyzePhoto(
            bytes: picked.bytes,
            fileName: picked.fileName,
          );
      if (!mounted || analysis == null) return;
      if (_nameController.text.trim().isEmpty) {
        _nameController.text = analysis.suggestedItemTitle;
      }
      _selectedCategory ??=
          ItemCategory.fromLabel(analysis.suggestedCategoryLabel);
      setState(() {});
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not access camera or gallery photo.'),
        ),
      );
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _datePicked = true;
      });
    }
  }

  Future<void> _submit(ItemReportType type) async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final category = _selectedCategory;
    if (category == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose an item category.')),
      );
      return;
    }

    final isFound = type == ItemReportType.found;
    final hasPin = _latitude != null && _longitude != null;
    final created = await ref.read(reportControllerProvider.notifier).submitReport(
          type: type,
          title: _nameController.text,
          category: category,
          eventDate: _selectedDate,
          location: _locationController.text,
          description: _descriptionController.text,
          currentLocation: isFound ? _descriptionController.text : null,
          latitude: _latitude,
          longitude: _longitude,
          locationSource: hasPin ? (_locationSource ?? 'manual') : null,
        );

    if (!mounted || created == null) return;

    _nameController.clear();
    _locationController.clear();
    _descriptionController.clear();
    setState(() {
      _selectedCategory = null;
      _selectedDate = DateTime.now();
      _datePicked = false;
      _locationEditedManually = false;
      _latitude = null;
      _longitude = null;
      _locationSource = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${created.typeLabel} report "${created.title}" published!',
        ),
      ),
    );
    context.push(AppRoutes.itemDetailsPath(created.id));
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(reportModeProvider);
    final formState = ref.watch(reportControllerProvider);
    final locationState = ref.watch(currentLocationProvider);
    final isLost = mode == HomeItemType.lost;
    final reportType = isLost ? ItemReportType.lost : ItemReportType.found;

    final dateLabel = _datePicked
        ? DateFormat('MMM d, y').format(_selectedDate)
        : 'Select date';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: AppSpacing.screenPadding,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isLost ? 'Report lost item' : 'Report found item',
                        style: AppTextStyles.h1,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      KanditButton.outlined(
                        label: isLost
                            ? 'Switch to found report'
                            : 'Switch to lost report',
                        size: KanditButtonSize.compact,
                        leadingIcon: SvgPicture.asset(
                          'assets/icons/arrow_right.svg',
                          width: 20,
                          height: 20,
                        ),
                        onPressed: formState.isSubmitting
                            ? null
                            : () =>
                                ref.read(reportModeProvider.notifier).toggle(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (formState.errorMessage != null) ...[
                        KanditBanner(
                          tone: KanditBannerTone.error,
                          message: formState.errorMessage!,
                          onDismiss: () => ref
                              .read(reportControllerProvider.notifier)
                              .clearError(),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      _PhotoAttachmentCard(
                        formState: formState,
                        onPickTap: formState.isSubmitting
                            ? null
                            : _pickAndAnalyzePhoto,
                        onRemoveTap: formState.isSubmitting
                            ? null
                            : () => ref
                                .read(reportControllerProvider.notifier)
                                .clearPhoto(),
                      ),
                      const SizedBox(height: AppSpacing.base),
                      KanditTextField(
                        controller: _nameController,
                        label: 'Item name',
                        hintText: 'e.g. Black backpack',
                        enabled: !formState.isSubmitting,
                        textInputAction: TextInputAction.next,
                        prefixIcon: const Icon(Icons.sell_outlined),
                        validator: KanditValidators.itemTitle,
                      ),
                      const SizedBox(height: AppSpacing.base),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Category',
                                  style: AppTextStyles.labelLarge,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                DropdownButtonFormField<ItemCategory>(
                                  initialValue: _selectedCategory,
                                  isExpanded: true,
                                  hint: Text(
                                    'Choose',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  decoration: const InputDecoration(
                                    prefixIcon: Icon(Icons.work_outline_rounded),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 12,
                                    ),
                                  ),
                                  items: [
                                    for (final cat in ItemCategory.values)
                                      DropdownMenuItem(
                                        value: cat,
                                        child: Text(
                                          cat.label,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: formState.isSubmitting
                                      ? null
                                      : (value) => setState(
                                            () => _selectedCategory = value,
                                          ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isLost ? 'Date lost' : 'Date found',
                                  style: AppTextStyles.labelLarge,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                InkWell(
                                  onTap:
                                      formState.isSubmitting ? null : _pickDate,
                                  borderRadius: AppRadii.input,
                                  child: InputDecorator(
                                    decoration: const InputDecoration(
                                      prefixIcon: Icon(
                                        Icons.calendar_today_outlined,
                                        size: 18,
                                      ),
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 14,
                                      ),
                                    ),
                                    child: Text(
                                      dateLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: _datePicked
                                            ? AppColors.textPrimary
                                            : AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.base),
                      KanditTextField(
                        controller: _locationController,
                        label: isLost ? 'Location lost' : 'Location found',
                        hintText: locationState.isLoading
                            ? 'Detecting current GPS location...'
                            : 'e.g. Library, 2nd floor',
                        enabled: !formState.isSubmitting,
                        textInputAction: TextInputAction.next,
                        prefixIcon: const Icon(Icons.location_on_outlined),
                        onChanged: (_) => _locationEditedManually = true,
                        validator: KanditValidators.itemLocation,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          KanditButton(
                            label: locationState.isLoading
                                ? 'Detecting GPS...'
                                : 'Use GPS',
                            variant: KanditButtonVariant.secondary,
                            size: KanditButtonSize.compact,
                            isExpanded: false,
                            isLoading: locationState.isLoading,
                            leadingIcon: const Icon(
                              Icons.my_location_rounded,
                              size: 16,
                            ),
                            onPressed: formState.isSubmitting ||
                                    locationState.isLoading
                                ? null
                                : () => _detectCurrentLocation(
                                      silentIfEmpty: false,
                                    ),
                          ),
                          KanditButton.outlined(
                            label: _latitude != null
                                ? 'Adjust on map'
                                : 'Pick on map',
                            size: KanditButtonSize.compact,
                            isExpanded: false,
                            leadingIcon: const Icon(
                              Icons.map_outlined,
                              size: 16,
                              color: AppColors.darkGreen,
                            ),
                            onPressed: formState.isSubmitting
                                ? null
                                : _openLocationPicker,
                          ),
                        ],
                      ),
                      if (_latitude != null && _longitude != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondarySurface,
                            borderRadius: AppRadii.mdRadius,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.pin_drop_outlined,
                                size: 16,
                                color: AppColors.darkGreen,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  '${_locationSource == 'gps' ? 'GPS pinned' : 'Map pinned'}: ${GeoDistance.formatCoordinates(_latitude!, _longitude!)}',
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: AppColors.darkGreen,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: formState.isSubmitting
                                    ? null
                                    : _clearPinnedCoordinates,
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (locationState.hasError &&
                          locationState.errorMessage != null &&
                          _latitude == null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        KanditBanner(
                          tone: KanditBannerTone.warning,
                          message: locationState.errorMessage!,
                          actionLabel: locationState.status ==
                                  CurrentLocationStatus.deniedForever
                              ? 'Settings'
                              : locationState.status ==
                                      CurrentLocationStatus.serviceDisabled
                                  ? 'GPS settings'
                                  : 'Retry',
                          onAction: () {
                            if (locationState.status ==
                                CurrentLocationStatus.deniedForever) {
                              ref
                                  .read(currentLocationProvider.notifier)
                                  .openAppSettings();
                            } else if (locationState.status ==
                                CurrentLocationStatus.serviceDisabled) {
                              ref
                                  .read(currentLocationProvider.notifier)
                                  .openLocationSettings();
                            } else {
                              _detectCurrentLocation(silentIfEmpty: false);
                            }
                          },
                          onDismiss: () => ref
                              .read(currentLocationProvider.notifier)
                              .clearError(),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.base),
                      KanditTextField(
                        controller: _descriptionController,
                        label: isLost
                            ? 'Description and unique marks'
                            : 'Where is the item now?',
                        hintText: isLost
                            ? 'e.g. Purple keychain, scratched corner'
                            : 'e.g. Left at Library front desk',
                        enabled: !formState.isSubmitting,
                        maxLines: 3,
                        minLines: 3,
                        prefixIcon: const Icon(Icons.description_outlined),
                        validator: KanditValidators.itemDescription,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.md,
                AppSpacing.screenHorizontal,
                AppSpacing.base,
              ),
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: KanditButton.primary(
                label: 'Submit report',
                isLoading: formState.isSubmitting,
                leadingIcon: const Icon(Icons.arrow_forward_rounded),
                onPressed: formState.isSubmitting
                    ? null
                    : () => _submit(reportType),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoAttachmentCard extends StatelessWidget {
  const _PhotoAttachmentCard({
    required this.formState,
    required this.onPickTap,
    required this.onRemoveTap,
  });

  final ReportFormState formState;
  final VoidCallback? onPickTap;
  final VoidCallback? onRemoveTap;

  @override
  Widget build(BuildContext context) {
    final bytes = formState.photoBytes;
    if (bytes == null) {
      return Material(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onPickTap,
          borderRadius: BorderRadius.circular(18),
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
                    'assets/icons/camera.svg',
                    width: 22,
                    height: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Add a photo',
                        style: AppTextStyles.labelLarge,
                      ),
                      Text(
                        'AI fills in the details',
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
    }

    final analysis = formState.analysis;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.secondarySurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: AppRadii.mdRadius,
            child: Image.memory(
              bytes,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formState.isAnalyzingPhoto
                      ? 'Analyzing photo...'
                      : analysis != null
                          ? 'Detected: ${analysis.suggestedItemTitle}'
                          : 'Photo attached',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  analysis?.summaryLine ?? 'Ready to upload with your report',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove photo',
            onPressed: onRemoveTap,
            icon: const Icon(Icons.close_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}

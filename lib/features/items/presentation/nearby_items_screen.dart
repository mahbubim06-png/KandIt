import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:kandit/core/constants/app_routes.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/core/shared/widgets/kandit_app_bar.dart';
import 'package:kandit/core/shared/widgets/kandit_banner.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/core/shared/widgets/kandit_empty_state.dart';
import 'package:kandit/core/shared/widgets/kandit_error_state.dart';
import 'package:kandit/core/shared/widgets/kandit_filter_chip.dart';
import 'package:kandit/core/shared/widgets/kandit_loading_view.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/domain/services/geo_distance.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/items/presentation/providers/location_providers.dart';
import 'package:kandit/features/items/presentation/widgets/item_thumbnail.dart';

/// Displays Lost & Found items near the user's current GPS position, allowing
/// radius filtering (`1 km` to `25 km`), Lost/Found type filtering, distance
/// sorting, and interactive Google Map exploration.
class NearbyItemsScreen extends ConsumerStatefulWidget {
  const NearbyItemsScreen({super.key});

  @override
  ConsumerState<NearbyItemsScreen> createState() => _NearbyItemsScreenState();
}

class _NearbyItemsScreenState extends ConsumerState<NearbyItemsScreen> {
  String _typeFilter = 'All';
  bool _showMap = false;

  @override
  void initState() {
    super.initState();
    // Request location lazily only when the user opens Nearby Items.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final loc = ref.read(currentLocationProvider);
      if (!loc.hasLocation && !loc.isLoading) {
        ref.read(currentLocationProvider.notifier).detectLocation();
      }
    });
  }

  String _formatRadius(double km) => '${km.toInt()} km';

  @override
  Widget build(BuildContext context) {
    final locationState = ref.watch(currentLocationProvider);
    final selectedRadius = ref.watch(nearbyRadiusKmProvider);
    final nearbyAsync = ref.watch(nearbyItemsProvider);
    final recentAsync = ref.watch(recentItemsProvider);
    final allRecentCount = recentAsync.asData?.value.length ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: KanditAppBar(
        title: 'Nearby items',
        subtitle: locationState.hasLocation
            ? locationState.point!.displayLabel
            : 'GPS location-based discovery',
        showBackButton: true,
        actions: [
          if (locationState.hasLocation)
            IconButton(
              tooltip: _showMap ? 'List view' : 'Map view',
              onPressed: () => setState(() => _showMap = !_showMap),
              icon: Icon(
                _showMap ? Icons.view_list_rounded : Icons.map_outlined,
                color: AppColors.darkGreen,
              ),
            ),
          IconButton(
            tooltip: 'Refresh GPS location',
            onPressed: locationState.isLoading
                ? null
                : () => ref
                    .read(currentLocationProvider.notifier)
                    .detectLocation(forceRefresh: true),
            icon: const Icon(Icons.my_location_rounded, color: AppColors.darkGreen),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.xs,
          AppSpacing.screenHorizontal,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _LocationStatusBanner(
              state: locationState,
              onDetect: () => ref
                  .read(currentLocationProvider.notifier)
                  .detectLocation(forceRefresh: true),
              onOpenSettings: () =>
                  ref.read(currentLocationProvider.notifier).openAppSettings(),
              onOpenGpsSettings: () => ref
                  .read(currentLocationProvider.notifier)
                  .openLocationSettings(),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Search radius',
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            KanditFilterChipGroup<double>(
              items: NearbyRadiusNotifier.optionsKm,
              selectedValue: selectedRadius,
              labelBuilder: _formatRadius,
              onSelected: (km) =>
                  ref.read(nearbyRadiusKmProvider.notifier).setRadius(km),
            ),
            const SizedBox(height: AppSpacing.sm),
            KanditFilterChipGroup<String>(
              items: const ['All', 'Lost', 'Found'],
              selectedValue: _typeFilter,
              labelBuilder: (v) => v,
              onSelected: (v) => setState(() => _typeFilter = v),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: Builder(
                builder: (context) {
                  if (locationState.isLoading && !locationState.hasLocation) {
                    return const KanditLoadingView(
                      message: 'Detecting your GPS location...',
                    );
                  }

                  if (!locationState.hasLocation) {
                    return _PermissionNeededState(
                      state: locationState,
                      onRetry: () => ref
                          .read(currentLocationProvider.notifier)
                          .detectLocation(forceRefresh: true),
                      onOpenAppSettings: () => ref
                          .read(currentLocationProvider.notifier)
                          .openAppSettings(),
                      onOpenLocationSettings: () => ref
                          .read(currentLocationProvider.notifier)
                          .openLocationSettings(),
                    );
                  }

                  return nearbyAsync.when(
                    loading: () => const KanditLoadingView(
                      message: 'Measuring distances...',
                    ),
                    error: (error, _) => KanditErrorState(
                      failure: error is Failure ? error : null,
                      message: error is Failure ? null : error.toString(),
                      onRetry: () => ref.invalidate(recentItemsProvider),
                    ),
                    data: (matches) {
                      final filtered = matches.where((m) {
                        return switch (_typeFilter) {
                          'Lost' => m.item.type == ItemReportType.lost,
                          'Found' => m.item.type == ItemReportType.found,
                          _ => true,
                        };
                      }).toList();

                      if (_showMap) {
                        return _NearbyMapView(
                          userLat: locationState.point!.latitude,
                          userLon: locationState.point!.longitude,
                          radiusKm: selectedRadius,
                          matches: filtered,
                          onItemTap: (item) => context.push(
                            AppRoutes.itemDetailsPath(item.id),
                          ),
                        );
                      }

                      if (filtered.isEmpty) {
                        final hasBiggerRadius =
                            selectedRadius < NearbyRadiusNotifier.optionsKm.last;
                        return KanditEmptyState(
                          title: 'No items within ${_formatRadius(selectedRadius)}',
                          message: allRecentCount == 0
                              ? 'No community reports are active yet.'
                              : 'Try expanding the radius or switching between Lost and Found.',
                          actionLabel: hasBiggerRadius
                              ? 'Expand to 25 km'
                              : 'Report an item',
                          onAction: () {
                            if (hasBiggerRadius) {
                              ref
                                  .read(nearbyRadiusKmProvider.notifier)
                                  .setRadius(25);
                            } else {
                              context.go(AppRoutes.report);
                            }
                          },
                        );
                      }

                      return RefreshIndicator(
                        color: AppColors.darkGreen,
                        onRefresh: () async {
                          await ref
                              .read(currentLocationProvider.notifier)
                              .detectLocation(forceRefresh: true);
                          ref.invalidate(recentItemsProvider);
                        },
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            final match = filtered[index];
                            return _NearbyItemTile(
                              match: match,
                              onTap: () => context.push(
                                AppRoutes.itemDetailsPath(match.item.id),
                              ),
                            );
                          },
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
    );
  }
}

class _LocationStatusBanner extends StatelessWidget {
  const _LocationStatusBanner({
    required this.state,
    required this.onDetect,
    required this.onOpenSettings,
    required this.onOpenGpsSettings,
  });

  final CurrentLocationState state;
  final VoidCallback onDetect;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenGpsSettings;

  @override
  Widget build(BuildContext context) {
    if (state.hasError && state.errorMessage != null) {
      return KanditBanner(
        tone: KanditBannerTone.warning,
        message: state.errorMessage!,
        actionLabel: state.status == CurrentLocationStatus.deniedForever
            ? 'Settings'
            : state.status == CurrentLocationStatus.serviceDisabled
                ? 'Enable GPS'
                : 'Retry',
        onAction: state.status == CurrentLocationStatus.deniedForever
            ? onOpenSettings
            : state.status == CurrentLocationStatus.serviceDisabled
                ? onOpenGpsSettings
                : onDetect,
      );
    }

    if (state.hasLocation) {
      final pt = state.point!;
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: AppColors.secondarySurface,
          borderRadius: AppRadii.mdRadius,
        ),
        child: Row(
          children: [
            const Icon(
              Icons.gps_fixed_rounded,
              size: 18,
              color: AppColors.darkGreen,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Near ${pt.displayLabel}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.darkGreen,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              GeoDistance.formatCoordinates(pt.latitude, pt.longitude),
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _PermissionNeededState extends StatelessWidget {
  const _PermissionNeededState({
    required this.state,
    required this.onRetry,
    required this.onOpenAppSettings,
    required this.onOpenLocationSettings,
  });

  final CurrentLocationState state;
  final VoidCallback onRetry;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onOpenLocationSettings;

  @override
  Widget build(BuildContext context) {
    final isDeniedForever =
        state.status == CurrentLocationStatus.deniedForever;
    final isServiceOff = state.status == CurrentLocationStatus.serviceDisabled;

    return Center(
      child: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.secondarySurface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_off_outlined,
                color: AppColors.darkGreen,
                size: 30,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              isServiceOff
                  ? 'GPS location is turned off'
                  : 'Location access needed',
              style: AppTextStyles.h3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              state.errorMessage ??
                  'Allow location access to calculate distances and discover lost and found items around you.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.base),
            KanditButton.primary(
              label: isDeniedForever
                  ? 'Open app settings'
                  : isServiceOff
                      ? 'Open GPS settings'
                      : 'Allow location access',
              isExpanded: false,
              onPressed: isDeniedForever
                  ? onOpenAppSettings
                  : isServiceOff
                      ? onOpenLocationSettings
                      : onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

class _NearbyItemTile extends StatelessWidget {
  const _NearbyItemTile({required this.match, required this.onTap});

  final NearbyItemMatch match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final item = match.item;
    final isFound = item.type == ItemReportType.found;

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
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: AppRadii.mdRadius,
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: ItemThumbnail(
                    imageUrl: item.imageUrl,
                    iconAsset: item.category.iconAsset,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isFound
                                ? AppColors.navActive
                                : AppColors.peachTint,
                            borderRadius: AppRadii.pillRadius,
                          ),
                          child: Text(
                            item.typeLabel,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: isFound
                                  ? AppColors.darkGreen
                                  : AppColors.accentBrown,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: const BoxDecoration(
                            color: AppColors.secondarySurface,
                            borderRadius: AppRadii.pillRadius,
                          ),
                          child: Text(
                            match.distanceBadge,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.darkGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.location} · ${item.relativeDateLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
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
}

class _NearbyMapView extends StatelessWidget {
  const _NearbyMapView({
    required this.userLat,
    required this.userLon,
    required this.radiusKm,
    required this.matches,
    required this.onItemTap,
  });

  final double userLat;
  final double userLon;
  final double radiusKm;
  final List<NearbyItemMatch> matches;
  final ValueChanged<LostFoundItem> onItemTap;

  @override
  Widget build(BuildContext context) {
    final center = LatLng(userLat, userLon);
    final zoom = switch (radiusKm) {
      <= 1 => 14.5,
      <= 3 => 13.0,
      <= 5 => 12.2,
      <= 10 => 11.2,
      _ => 10.0,
    };

    return ClipRRect(
      borderRadius: AppRadii.card,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.base),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: AppRadii.card,
        ),
        child: Stack(
          children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(target: center, zoom: zoom),
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
              circles: {
                Circle(
                  circleId: const CircleId('nearby_radius'),
                  center: center,
                  radius: radiusKm * 1000,
                  fillColor: AppColors.darkGreen.withValues(alpha: 0.12),
                  strokeColor: AppColors.darkGreen.withValues(alpha: 0.5),
                  strokeWidth: 2,
                ),
              },
              markers: {
                for (final match in matches)
                  Marker(
                    markerId: MarkerId(match.item.id),
                    position: LatLng(
                      match.item.latitude!,
                      match.item.longitude!,
                    ),
                    icon: BitmapDescriptor.defaultMarkerWithHue(
                      match.item.type == ItemReportType.found
                          ? BitmapDescriptor.hueGreen
                          : BitmapDescriptor.hueOrange,
                    ),
                    infoWindow: InfoWindow(
                      title: '${match.item.title} (${match.compactDistance})',
                      snippet: '${match.item.typeLabel} · ${match.item.location}',
                      onTap: () => onItemTap(match.item),
                    ),
                  ),
              },
            ),
            Positioned(
              left: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.95),
                  borderRadius: AppRadii.pillRadius,
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      'assets/icons/pin.svg',
                      width: 16,
                      height: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${matches.length} item${matches.length == 1 ? '' : 's'} within ${radiusKm.toInt()} km',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.darkGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

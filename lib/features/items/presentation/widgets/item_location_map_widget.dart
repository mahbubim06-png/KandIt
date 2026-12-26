import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/domain/services/geo_distance.dart';

/// Displays an interactive Google Map preview for a reported [LostFoundItem]'s
/// pinned coordinates, styled to match KandIt's warm surface cards.
class ItemLocationMapCard extends StatelessWidget {
  const ItemLocationMapCard({
    super.key,
    required this.item,
    this.distanceLabel,
    this.onOpenFullMap,
  });

  final LostFoundItem item;
  final String? distanceLabel;
  final VoidCallback? onOpenFullMap;

  @override
  Widget build(BuildContext context) {
    final lat = item.latitude;
    final lon = item.longitude;
    if (lat == null || lon == null) {
      return const SizedBox.shrink();
    }

    final target = LatLng(lat, lon);
    final isFound = item.type == ItemReportType.found;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadii.card,
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 190,
            child: Stack(
              fit: StackFit.expand,
              children: [
                GoogleMap(
                  key: ValueKey('item_map_${item.id}_${lat}_$lon'),
                  initialCameraPosition: CameraPosition(
                    target: target,
                    zoom: 15.5,
                  ),
                  markers: {
                    Marker(
                      markerId: MarkerId(item.id),
                      position: target,
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                        isFound
                            ? BitmapDescriptor.hueGreen
                            : BitmapDescriptor.hueOrange,
                      ),
                      infoWindow: InfoWindow(
                        title: item.title,
                        snippet: item.location,
                      ),
                    ),
                  },
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: true,
                  myLocationButtonEnabled: false,
                  gestureRecognizers: const <Factory<
                      OneSequenceGestureRecognizer>>{
                    Factory<OneSequenceGestureRecognizer>(
                      EagerGestureRecognizer.new,
                    ),
                  },
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.94),
                      borderRadius: AppRadii.pillRadius,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.locationSource == 'gps'
                              ? Icons.gps_fixed_rounded
                              : Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.darkGreen,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          item.locationSource == 'gps'
                              ? 'GPS pinned location'
                              : 'Pinned map location',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.darkGreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (distanceLabel != null)
                  Positioned(
                    bottom: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.darkGreen,
                        borderRadius: AppRadii.pillRadius,
                      ),
                      child: Text(
                        distanceLabel!,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.surface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 10,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.pin_drop_outlined,
                  size: 18,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    GeoDistance.formatCoordinates(lat, lon),
                    style: AppTextStyles.bodySmall,
                  ),
                ),
                if (onOpenFullMap != null)
                  TextButton.icon(
                    onPressed: onOpenFullMap,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.darkGreen,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.open_in_full_rounded, size: 15),
                    label: const Text('Expand map'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-screen Google Map dialog/page to inspect a single item's pinned location.
class ItemFullMapScreen extends StatelessWidget {
  const ItemFullMapScreen({
    super.key,
    required this.item,
    this.userLatitude,
    this.userLongitude,
  });

  final LostFoundItem item;
  final double? userLatitude;
  final double? userLongitude;

  @override
  Widget build(BuildContext context) {
    final lat = item.latitude ?? 0;
    final lon = item.longitude ?? 0;
    final target = LatLng(lat, lon);
    final hasUser = userLatitude != null && userLongitude != null;

    final distanceKm = (item.hasCoordinates && hasUser)
        ? GeoDistance.calculateKm(userLatitude!, userLongitude!, lat, lon)
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        title: Text(item.title, style: AppTextStyles.h3),
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: GoogleMap(
              initialCameraPosition: CameraPosition(target: target, zoom: 16),
              myLocationEnabled: hasUser,
              myLocationButtonEnabled: true,
              markers: {
                Marker(
                  markerId: MarkerId(item.id),
                  position: target,
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    item.type == ItemReportType.found
                        ? BitmapDescriptor.hueGreen
                        : BitmapDescriptor.hueOrange,
                  ),
                  infoWindow: InfoWindow(
                    title: item.title,
                    snippet: item.location,
                  ),
                ),
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: AppSpacing.screenPadding,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: AppColors.darkGreen,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(item.location, style: AppTextStyles.labelLarge),
                        Text(
                          distanceKm != null
                              ? '${GeoDistance.formatAway(distanceKm)} · ${GeoDistance.formatCoordinates(lat, lon)}'
                              : GeoDistance.formatCoordinates(lat, lon),
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

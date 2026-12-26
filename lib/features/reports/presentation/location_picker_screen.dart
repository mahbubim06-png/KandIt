import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:kandit/core/shared/widgets/kandit_app_bar.dart';
import 'package:kandit/core/shared/widgets/kandit_banner.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/core/shared/widgets/kandit_text_field.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/features/items/domain/services/geo_distance.dart';
import 'package:kandit/features/items/presentation/providers/location_providers.dart';

/// Selected location payload returned from [LocationPickerScreen].
class PickedLocationResult {
  const PickedLocationResult({
    required this.label,
    required this.latitude,
    required this.longitude,
    required this.isAutoDetected,
  });

  final String label;
  final double latitude;
  final double longitude;
  final bool isAutoDetected;
}

/// Interactive Google Map picker allowing users to search, tap on the map, or
/// recenter to GPS to choose or adjust an item's location.
class LocationPickerScreen extends ConsumerStatefulWidget {
  const LocationPickerScreen({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialLabel,
  });

  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialLabel;

  @override
  ConsumerState<LocationPickerScreen> createState() =>
      _LocationPickerScreenState();
}

class _LocationPickerScreenState extends ConsumerState<LocationPickerScreen> {
  static const LatLng _fallbackCenter = LatLng(10.0159, 76.3419);

  late LatLng _selectedPin;
  late final TextEditingController _searchController = TextEditingController();
  late final TextEditingController _labelController =
      TextEditingController(text: widget.initialLabel ?? '');

  GoogleMapController? _mapController;
  bool _resolving = false;
  bool _isGpsSource = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    if (widget.initialLatitude != null && widget.initialLongitude != null) {
      _selectedPin = LatLng(widget.initialLatitude!, widget.initialLongitude!);
    } else {
      final cached = ref.read(currentLocationProvider).point;
      _selectedPin = cached != null
          ? LatLng(cached.latitude, cached.longitude)
          : _fallbackCenter;
      if (_labelController.text.trim().isEmpty && cached != null) {
        _labelController.text = cached.displayLabel;
        _isGpsSource = true;
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _labelController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _selectCoordinate(
    LatLng pos, {
    required bool fromGps,
    bool moveCamera = false,
  }) async {
    setState(() {
      _selectedPin = pos;
      _resolving = true;
      _isGpsSource = fromGps;
      _statusMessage = null;
    });
    if (moveCamera) {
      await _mapController?.animateCamera(CameraUpdate.newLatLngZoom(pos, 16));
    }

    final resolved = await ref
        .read(locationServiceProvider)
        .reverseGeocode(pos.latitude, pos.longitude);
    if (!mounted) return;

    setState(() {
      _resolving = false;
      _labelController.text = resolved.displayLabel;
    });
  }

  Future<void> _useCurrentGps() async {
    setState(() {
      _resolving = true;
      _statusMessage = null;
    });
    final point = await ref
        .read(currentLocationProvider.notifier)
        .detectLocation(forceRefresh: true);
    if (!mounted) return;

    final locState = ref.read(currentLocationProvider);
    if (point == null) {
      setState(() {
        _resolving = false;
        _statusMessage =
            locState.errorMessage ?? 'Could not detect current location.';
      });
      return;
    }

    final target = LatLng(point.latitude, point.longitude);
    setState(() {
      _selectedPin = target;
      _resolving = false;
      _isGpsSource = true;
      _labelController.text = point.displayLabel;
    });
    await _mapController?.animateCamera(CameraUpdate.newLatLngZoom(target, 16));
  }

  Future<void> _searchPlace() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _resolving = true;
      _statusMessage = null;
    });
    final result = await ref.read(locationServiceProvider).searchAddress(query);
    if (!mounted) return;

    if (result == null) {
      setState(() {
        _resolving = false;
        _statusMessage =
            'Could not find "$query" on the map. Tap directly on the map or refine the label below.';
      });
      return;
    }

    final target = LatLng(result.latitude, result.longitude);
    setState(() {
      _selectedPin = target;
      _resolving = false;
      _isGpsSource = false;
      _labelController.text = query;
    });
    await _mapController?.animateCamera(CameraUpdate.newLatLngZoom(target, 15.5));
  }

  void _confirm() {
    final labelText = _labelController.text.trim().isNotEmpty
        ? _labelController.text.trim()
        : GeoDistance.formatCoordinates(
            _selectedPin.latitude,
            _selectedPin.longitude,
          );
    context.pop(
      PickedLocationResult(
        label: labelText,
        latitude: _selectedPin.latitude,
        longitude: _selectedPin.longitude,
        isAutoDetected: _isGpsSource,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locationState = ref.watch(currentLocationProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const KanditAppBar(
        title: 'Select location',
        showBackButton: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.xs,
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: KanditSearchField(
                    controller: _searchController,
                    hintText: 'Search area, street, or landmark...',
                    onSubmitted: (_) => _searchPlace(),
                    onClear: () => _searchController.clear(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                KanditButton.secondary(
                  label: 'Find',
                  size: KanditButtonSize.compact,
                  isExpanded: false,
                  onPressed: _resolving ? null : _searchPlace,
                ),
              ],
            ),
          ),
          if (_statusMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                0,
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
              ),
              child: KanditBanner(
                tone: KanditBannerTone.warning,
                message: _statusMessage!,
                actionLabel: locationState.status ==
                        CurrentLocationStatus.deniedForever
                    ? 'App settings'
                    : locationState.status ==
                            CurrentLocationStatus.serviceDisabled
                        ? 'GPS settings'
                        : null,
                onAction: locationState.status ==
                        CurrentLocationStatus.deniedForever
                    ? () => ref
                        .read(currentLocationProvider.notifier)
                        .openAppSettings()
                    : locationState.status ==
                            CurrentLocationStatus.serviceDisabled
                        ? () => ref
                            .read(currentLocationProvider.notifier)
                            .openLocationSettings()
                        : null,
              ),
            ),
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _selectedPin,
                    zoom: 15,
                  ),
                  onMapCreated: (controller) => _mapController = controller,
                  onTap: (pos) =>
                      _selectCoordinate(pos, fromGps: false, moveCamera: true),
                  myLocationEnabled: locationState.hasLocation,
                  myLocationButtonEnabled: false,
                  markers: {
                    Marker(
                      markerId: const MarkerId('selected_location'),
                      position: _selectedPin,
                      draggable: true,
                      onDragEnd: (pos) =>
                          _selectCoordinate(pos, fromGps: false),
                    ),
                  },
                  gestureRecognizers: const <Factory<
                      OneSequenceGestureRecognizer>>{
                    Factory<OneSequenceGestureRecognizer>(
                      EagerGestureRecognizer.new,
                    ),
                  },
                ),
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: FloatingActionButton.small(
                    heroTag: 'picker_gps_fab',
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.darkGreen,
                    tooltip: 'Use current GPS location',
                    onPressed: _resolving ? null : _useCurrentGps,
                    child: _resolving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location_rounded),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.md,
                AppSpacing.screenHorizontal,
                AppSpacing.base,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
                borderRadius: AppRadii.bottomSheet,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Coordinates: ${GeoDistance.formatCoordinates(_selectedPin.latitude, _selectedPin.longitude)}',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  KanditTextField(
                    controller: _labelController,
                    label: 'Location name',
                    hintText: 'e.g. Library, 2nd floor',
                    prefixIcon: const Icon(Icons.location_on_outlined),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  KanditButton.primary(
                    label: 'Use this location',
                    onPressed: _confirm,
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

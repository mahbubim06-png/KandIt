import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kandit/core/services/location_service.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/domain/services/geo_distance.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';

/// Overridable GPS + Geocoding service provider. Production builds use
/// [GeolocatorLocationService]; widget tests can inject a deterministic fake.
final locationServiceProvider = Provider<LocationService>(
  (ref) => const GeolocatorLocationService(),
);

/// Current lazy location state across the app (never requests permission at
/// app startup — only when [CurrentLocationNotifier.detectLocation] is called).
enum CurrentLocationStatus {
  idle,
  loading,
  granted,
  denied,
  deniedForever,
  serviceDisabled,
  error,
}

class CurrentLocationState {
  const CurrentLocationState({
    this.status = CurrentLocationStatus.idle,
    this.point,
    this.errorMessage,
  });

  final CurrentLocationStatus status;
  final LocationPoint? point;
  final String? errorMessage;

  bool get isLoading => status == CurrentLocationStatus.loading;
  bool get hasLocation => point != null;
  bool get hasError =>
      status == CurrentLocationStatus.denied ||
      status == CurrentLocationStatus.deniedForever ||
      status == CurrentLocationStatus.serviceDisabled ||
      status == CurrentLocationStatus.error;

  CurrentLocationState copyWith({
    CurrentLocationStatus? status,
    LocationPoint? point,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CurrentLocationState(
      status: status ?? this.status,
      point: point ?? this.point,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class CurrentLocationNotifier extends Notifier<CurrentLocationState> {
  @override
  CurrentLocationState build() => const CurrentLocationState();

  /// Requests permission (only when needed) and resolves the current GPS fix.
  Future<LocationPoint?> detectLocation({bool forceRefresh = false}) async {
    if (!forceRefresh && state.hasLocation && state.point != null) {
      return state.point;
    }
    if (state.isLoading) return null;

    state = state.copyWith(
      status: CurrentLocationStatus.loading,
      clearError: true,
    );

    final result = await ref.read(locationServiceProvider).getCurrentLocation();
    if (!ref.mounted) return null;

    switch (result.status) {
      case LocationAccessStatus.granted:
        state = CurrentLocationState(
          status: CurrentLocationStatus.granted,
          point: result.point,
        );
        return result.point;
      case LocationAccessStatus.denied:
        state = CurrentLocationState(
          status: CurrentLocationStatus.denied,
          point: state.point,
          errorMessage: result.errorMessage ?? 'Location permission denied.',
        );
        return null;
      case LocationAccessStatus.deniedForever:
        state = CurrentLocationState(
          status: CurrentLocationStatus.deniedForever,
          point: state.point,
          errorMessage: result.errorMessage ??
              'Location access is permanently denied in settings.',
        );
        return null;
      case LocationAccessStatus.serviceDisabled:
        state = CurrentLocationState(
          status: CurrentLocationStatus.serviceDisabled,
          point: state.point,
          errorMessage:
              result.errorMessage ?? 'Location services (GPS) are disabled.',
        );
        return null;
      case LocationAccessStatus.error:
        state = CurrentLocationState(
          status: CurrentLocationStatus.error,
          point: state.point,
          errorMessage: result.errorMessage ?? 'Could not fetch GPS location.',
        );
        return null;
    }
  }

  void clearError() {
    if (state.point != null) {
      state = CurrentLocationState(
        status: CurrentLocationStatus.granted,
        point: state.point,
      );
    } else {
      state = const CurrentLocationState();
    }
  }

  Future<bool> openAppSettings() =>
      ref.read(locationServiceProvider).openAppSettings();

  Future<bool> openLocationSettings() =>
      ref.read(locationServiceProvider).openLocationSettings();
}

final currentLocationProvider =
    NotifierProvider<CurrentLocationNotifier, CurrentLocationState>(
  CurrentLocationNotifier.new,
);

/// Selected search radius (in km) for Nearby Items discovery.
class NearbyRadiusNotifier extends Notifier<double> {
  static const List<double> optionsKm = [1, 3, 5, 10, 25];

  @override
  double build() => 5;

  void setRadius(double km) {
    state = km;
  }
}

final nearbyRadiusKmProvider =
    NotifierProvider<NearbyRadiusNotifier, double>(NearbyRadiusNotifier.new);

/// An item paired with its computed distance from the user's current position.
class NearbyItemMatch {
  const NearbyItemMatch({
    required this.item,
    required this.distanceKm,
  });

  final LostFoundItem item;
  final double distanceKm;

  String get distanceBadge => GeoDistance.formatAway(distanceKm);
  String get compactDistance => GeoDistance.formatCompact(distanceKm);
}

/// Real-time active items within [nearbyRadiusKmProvider] sorted nearest-first.
final nearbyItemsProvider =
    Provider.autoDispose<AsyncValue<List<NearbyItemMatch>>>((ref) {
  final itemsAsync = ref.watch(recentItemsProvider);
  final locationState = ref.watch(currentLocationProvider);
  final radiusKm = ref.watch(nearbyRadiusKmProvider);

  return itemsAsync.whenData((items) {
    final userPoint = locationState.point;
    if (userPoint == null) return const <NearbyItemMatch>[];

    final matches = <NearbyItemMatch>[];
    for (final item in items) {
      if (!item.hasCoordinates) continue;
      final km = GeoDistance.calculateKm(
        userPoint.latitude,
        userPoint.longitude,
        item.latitude!,
        item.longitude!,
      );
      if (km <= radiusKm) {
        matches.add(NearbyItemMatch(item: item, distanceKm: km));
      }
    }
    matches.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return matches;
  });
});

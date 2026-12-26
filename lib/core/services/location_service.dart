import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Outcome of a lazy GPS location request.
enum LocationAccessStatus {
  granted,
  denied,
  deniedForever,
  serviceDisabled,
  error,
}

/// Resolved geographic coordinate and human-friendly address summary.
class LocationPoint {
  const LocationPoint({
    required this.latitude,
    required this.longitude,
    this.addressLabel,
    this.shortLabel,
  });

  final double latitude;
  final double longitude;
  final String? addressLabel;
  final String? shortLabel;

  String get displayLabel {
    final preferred = (addressLabel ?? shortLabel ?? '').trim();
    if (preferred.isNotEmpty) return preferred;
    return '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocationPoint &&
          runtimeType == other.runtimeType &&
          latitude == other.latitude &&
          longitude == other.longitude &&
          addressLabel == other.addressLabel &&
          shortLabel == other.shortLabel;

  @override
  int get hashCode =>
      Object.hash(latitude, longitude, addressLabel, shortLabel);
}

/// Structured result of requesting GPS access & current position.
class LocationFetchResult {
  const LocationFetchResult({
    required this.status,
    this.point,
    this.errorMessage,
  });

  const LocationFetchResult.granted(LocationPoint point)
      : this(status: LocationAccessStatus.granted, point: point);

  const LocationFetchResult.denied(String message)
      : this(status: LocationAccessStatus.denied, errorMessage: message);

  const LocationFetchResult.deniedForever(String message)
      : this(status: LocationAccessStatus.deniedForever, errorMessage: message);

  const LocationFetchResult.serviceDisabled(String message)
      : this(
          status: LocationAccessStatus.serviceDisabled,
          errorMessage: message,
        );

  const LocationFetchResult.error(String message)
      : this(status: LocationAccessStatus.error, errorMessage: message);

  final LocationAccessStatus status;
  final LocationPoint? point;
  final String? errorMessage;

  bool get isSuccess =>
      status == LocationAccessStatus.granted && point != null;
}

/// Abstraction over platform GPS, permission prompts, and geocoding so widgets
/// and controllers can be unit-tested cleanly without platform channels.
abstract interface class LocationService {
  /// Requests location permission (if needed) and resolves the current GPS
  /// position along with a best-effort street/area address label.
  Future<LocationFetchResult> getCurrentLocation();

  /// Converts [latitude]/[longitude] into a readable address if possible.
  Future<LocationPoint> reverseGeocode(double latitude, double longitude);

  /// Resolves a typed street or venue query to coordinates.
  Future<LocationPoint?> searchAddress(String query);

  /// Opens the OS app settings page (used when permission is denied forever).
  Future<bool> openAppSettings();

  /// Opens OS device location settings (used when GPS is turned off).
  Future<bool> openLocationSettings();
}

/// Production [LocationService] backed by `geolocator` and `geocoding`.
class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<LocationFetchResult> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationFetchResult.serviceDisabled(
          'Location services (GPS) are turned off. Please enable GPS in settings.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const LocationFetchResult.denied(
            'Location permission was denied. You can still type a location or pick one on the map.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationFetchResult.deniedForever(
          'Location access is permanently denied. Open app settings to allow location access.',
        );
      }

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 12),
          ),
        );
      } on TimeoutException {
        position = await Geolocator.getLastKnownPosition();
      } on LocationServiceDisabledException {
        return const LocationFetchResult.serviceDisabled(
          'Location services (GPS) are turned off. Please enable GPS to continue.',
        );
      }

      position ??= await Geolocator.getLastKnownPosition();
      if (position == null) {
        return const LocationFetchResult.error(
          'Could not get a GPS fix right now. Try stepping near a window or pick on the map.',
        );
      }

      final resolved = await reverseGeocode(
        position.latitude,
        position.longitude,
      );
      return LocationFetchResult.granted(resolved);
    } on PermissionDeniedException {
      return const LocationFetchResult.denied(
        'Location permission is required to detect your current location.',
      );
    } on LocationServiceDisabledException {
      return const LocationFetchResult.serviceDisabled(
        'Location services (GPS) are turned off. Please turn on GPS.',
      );
    } catch (_) {
      return const LocationFetchResult.error(
        'Unable to read GPS location right now. Please try again or enter it manually.',
      );
    }
  }

  @override
  Future<LocationPoint> reverseGeocode(
    double latitude,
    double longitude,
  ) async {
    final fallback =
        '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
    if (kIsWeb) {
      return LocationPoint(
        latitude: latitude,
        longitude: longitude,
        addressLabel: fallback,
        shortLabel: fallback,
      );
    }
    try {
      final geocoding = Geocoding();
      final placemarks = await geocoding
          .placemarkFromCoordinates(latitude, longitude)
          .timeout(const Duration(seconds: 6));
      if (placemarks.isEmpty) {
        return LocationPoint(
          latitude: latitude,
          longitude: longitude,
          addressLabel: fallback,
          shortLabel: fallback,
        );
      }
      final place = placemarks.first;
      final streetParts = <String>[
        if ((place.name ?? '').trim().isNotEmpty &&
            place.name!.trim() != (place.street ?? '').trim())
          place.name!.trim(),
        if ((place.street ?? '').trim().isNotEmpty) place.street!.trim(),
        if ((place.subLocality ?? '').trim().isNotEmpty)
          place.subLocality!.trim(),
        if ((place.locality ?? '').trim().isNotEmpty) place.locality!.trim(),
      ];

      final deduped = <String>[];
      for (final part in streetParts) {
        if (!deduped.any((e) => e.toLowerCase() == part.toLowerCase())) {
          deduped.add(part);
        }
      }

      final address =
          deduped.isEmpty ? fallback : deduped.take(3).join(', ');
      final short = (place.subLocality?.trim().isNotEmpty == true)
          ? '${place.subLocality!.trim()}, ${place.locality?.trim() ?? ''}'.trim().replaceAll(RegExp(r',$'), '')
          : (place.locality?.trim().isNotEmpty == true)
              ? place.locality!.trim()
              : address;

      return LocationPoint(
        latitude: latitude,
        longitude: longitude,
        addressLabel: address,
        shortLabel: short,
      );
    } catch (_) {
      return LocationPoint(
        latitude: latitude,
        longitude: longitude,
        addressLabel: fallback,
        shortLabel: fallback,
      );
    }
  }

  @override
  Future<LocationPoint?> searchAddress(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty || kIsWeb) return null;
    try {
      final geocoding = Geocoding();
      final results = await geocoding
          .locationFromAddress(trimmed)
          .timeout(const Duration(seconds: 6));
      if (results.isEmpty) return null;
      final first = results.first;
      return LocationPoint(
        latitude: first.latitude,
        longitude: first.longitude,
        addressLabel: trimmed,
        shortLabel: trimmed,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}

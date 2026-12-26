import 'package:kandit/core/services/location_service.dart';

/// Deterministic in-memory [LocationService] for widget & provider tests.
class FakeLocationService implements LocationService {
  FakeLocationService({
    LocationFetchResult? nextResult,
    this.addressSearchResult,
  }) : nextResult = nextResult ??
            const LocationFetchResult.granted(
              LocationPoint(
                latitude: 10.0159,
                longitude: 76.3419,
                addressLabel: 'InfoPark, Kakkanad, Kochi',
                shortLabel: 'Kakkanad, Kochi',
              ),
            );

  LocationFetchResult nextResult;
  LocationPoint? addressSearchResult;
  int getCurrentLocationCalls = 0;
  int openAppSettingsCalls = 0;
  int openLocationSettingsCalls = 0;

  @override
  Future<LocationFetchResult> getCurrentLocation() async {
    getCurrentLocationCalls++;
    return nextResult;
  }

  @override
  Future<LocationPoint> reverseGeocode(double latitude, double longitude) async {
    return LocationPoint(
      latitude: latitude,
      longitude: longitude,
      addressLabel: 'Pinned Area (${latitude.toStringAsFixed(3)}, ${longitude.toStringAsFixed(3)})',
      shortLabel: 'Pinned Area',
    );
  }

  @override
  Future<LocationPoint?> searchAddress(String query) async {
    return addressSearchResult;
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalls++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openLocationSettingsCalls++;
    return true;
  }
}

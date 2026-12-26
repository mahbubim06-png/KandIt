import 'dart:math' as math;

/// Pure-Dart geographic distance & formatting helpers using the Haversine
/// formula.
abstract final class GeoDistance {
  static const double _earthRadiusKm = 6371.0;

  /// Computes great-circle distance in kilometers between two WGS-84 points.
  static double calculateKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final rLat1 = _toRadians(lat1);
    final rLat2 = _toRadians(lat2);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rLat1) *
            math.cos(rLat2) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  /// Formats a distance like `340 m` or `2.4 km`.
  static String formatCompact(double km) {
    if (km < 1.0) {
      final meters = math.max(10, ((km * 1000) / 10).round() * 10);
      return '$meters m';
    }
    if (km < 10.0) {
      return '${km.toStringAsFixed(1)} km';
    }
    return '${km.round()} km';
  }

  /// Formats a user-facing distance badge like `340 m away` or `2.4 km away`.
  static String formatAway(double km) => '${formatCompact(km)} away';

  /// Formats raw coordinates cleanly as fallback label when geocoding fails.
  static String formatCoordinates(double lat, double lon) =>
      '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}';

  static double _toRadians(double degrees) => degrees * (math.pi / 180.0);
}

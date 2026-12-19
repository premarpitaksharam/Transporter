import 'dart:math' as math;

/// Geography helpers.
///
/// IMPORTANT — this is an ESTIMATE, not real road distance.
/// Phase 1 has no Google Maps integration, so we compute the straight-line
/// ("as the crow flies") distance with the Haversine formula and multiply it
/// by a road factor. In Phase 2 the backend will call the Google Maps
/// Distance Matrix / Routes API to get the true driving distance.
class GeoUtils {
  GeoUtils._();

  static const double _earthRadiusKm = 6371;

  /// Roads are rarely straight. 1.3 is a common rule of thumb for Indian
  /// city and highway routes.
  static const double roadFactor = 1.3;

  static double straightLineKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final dLat = _rad(lat2 - lat1);
    final dLng = _rad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(lat1)) *
            math.cos(_rad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  static double estimatedRoadKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) =>
      straightLineKm(lat1, lng1, lat2, lng2) * roadFactor;

  static double _rad(double deg) => deg * math.pi / 180;
}

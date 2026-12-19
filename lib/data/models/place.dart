/// A location on the map: pickup, destination or an extra stop.
class Place {
  const Place({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.lat,
    required this.lng,
    this.details = '',
  });

  final String id;

  /// Short name, e.g. "Andheri East".
  final String name;

  /// Full address line from the map/search.
  final String address;
  final String city;

  /// GPS coordinates.
  final double lat;
  final double lng;

  /// Extra details typed by the customer: building, floor, landmark.
  final String details;

  Place withDetails(String newDetails) => Place(
        id: id,
        name: name,
        address: address,
        city: city,
        lat: lat,
        lng: lng,
        details: newDetails,
      );

  String get gpsText => '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
}

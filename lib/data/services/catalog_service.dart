import '../mock/mock_places.dart';
import '../mock/mock_vehicle_categories.dart';
import '../models/place.dart';
import '../models/vehicle_category.dart';

/// Lists the administrator maintains: vehicle types and locations.
abstract class CatalogService {
  /// Called once by the splash screen, before any list is used.
  Future<void> load();

  /// Vehicle types customers can book.
  List<VehicleCategory> get vehicleCategories;
  List<Place> get places;

  /// Also finds types that are no longer bookable (for older vehicles).
  VehicleCategory? categoryById(String id);
}

/// ⚠️ MOCK — the sample lists from `lib/data/mock/`.
class MockCatalogService implements CatalogService {
  const MockCatalogService();

  @override
  Future<void> load() async {}

  @override
  List<VehicleCategory> get vehicleCategories => mockVehicleCategories;

  @override
  List<Place> get places => mockPlaces;

  @override
  VehicleCategory? categoryById(String id) =>
      mockVehicleCategories.where((c) => c.id == id).firstOrNull;
}

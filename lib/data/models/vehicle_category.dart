import 'enums.dart';

/// A type of vehicle the platform offers, e.g. "Truck 14 ft (closed)".
///
/// The administrator manages these (Phase 3 admin dashboard). The capacity
/// and internal dimensions are the limits used by the recommendation engine.
class VehicleCategory {
  const VehicleCategory({
    required this.id,
    required this.name,
    required this.description,
    required this.bodyType,
    required this.payloadKg,
    required this.lengthM,
    required this.widthM,
    required this.heightM,
    required this.sizeClass,
    required this.typicalUse,
  });

  final String id;
  final String name;
  final String description;
  final VehicleBodyType bodyType;

  /// Maximum permitted payload (legal/technical limit). Never exceeded.
  final double payloadKg;

  // Internal loading space.
  final double lengthM;
  final double widthM;
  final double heightM;

  /// 0 = smallest … 6 = largest. Used only to draw the illustration.
  final int sizeClass;
  final String typicalUse;

  double get volumeM3 => lengthM * widthM * heightM;
  double get floorAreaM2 => lengthM * widthM;
}

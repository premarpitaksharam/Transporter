/// Fixed lists of choices used across the app.
///
/// Dart "enhanced enums" let each value carry extra data (like a display
/// label), which keeps that information next to the value it describes.
library;

enum UserRole {
  customer('Customer'),
  transporter('Transporter');

  const UserRole(this.label);
  final String label;
}

enum CustomerType {
  individual('Individual'),
  business('Business / Organisation');

  const CustomerType(this.label);
  final String label;
}

enum TransporterType {
  individual('Individual vehicle owner'),
  fleet('Transport company / Fleet owner');

  const TransporterType(this.label);
  final String label;
}

/// Units the customer can enter dimensions in.
enum LengthUnit {
  cm('cm', 0.01),
  metre('m', 1),
  inch('inch', 0.0254),
  feet('ft', 0.3048);

  const LengthUnit(this.label, this.toMetres);
  final String label;

  /// Multiply a value in this unit by [toMetres] to get metres.
  final double toMetres;
}

/// Units the customer can enter weight in.
enum WeightUnit {
  kg('kg', 1),
  tonne('tonne', 1000);

  const WeightUnit(this.label, this.toKg);
  final String label;
  final double toKg;
}

/// The kind of goods. The flags drive the vehicle recommendation:
/// - [keepUpright]: item may only be rotated flat on the floor, never tipped
///   on its side, and nothing can be stacked on it.
/// - [needsClosedBody]: must travel in a covered/closed vehicle.
/// - [needsSpecialHandling]: adds a special handling charge to the fare.
enum GoodsType {
  general('General goods'),
  furniture('Furniture'),
  construction('Construction material'),
  machinery('Machinery', keepUpright: true, needsSpecialHandling: true),
  agricultural('Agricultural goods'),
  electronics('Electronics',
      keepUpright: true, needsClosedBody: true, needsSpecialHandling: true),
  fragile('Fragile goods',
      keepUpright: true, needsClosedBody: true, needsSpecialHandling: true),
  perishable('Perishable goods', needsClosedBody: true),
  other('Other');

  const GoodsType(
    this.label, {
    this.keepUpright = false,
    this.needsClosedBody = false,
    this.needsSpecialHandling = false,
  });

  final String label;
  final bool keepUpright;
  final bool needsClosedBody;
  final bool needsSpecialHandling;
}

enum VehicleBodyType {
  open('Open body'),
  closed('Closed container'),
  flatbed('Flatbed');

  const VehicleBodyType(this.label);
  final String label;
}

/// Booking life-cycle. The order of values matters: the tracking timeline
/// shows them in this order.
enum BookingStatus {
  requested('Booking requested'),
  assigned('Transporter assigned'),
  confirmed('Transporter confirmed'),
  approachingPickup('Vehicle approaching pickup'),
  loaded('Goods loaded'),
  inTransit('Shipment in transit'),
  reachedDestination('Reached destination'),
  delivered('Delivery completed'),
  rejectedByTransporter('Declined by transporter'),
  cancelled('Cancelled');

  const BookingStatus(this.label);
  final String label;

  /// The 8 normal stages shown on the tracking timeline.
  static const journey = [
    requested,
    assigned,
    confirmed,
    approachingPickup,
    loaded,
    inTransit,
    reachedDestination,
    delivered,
  ];

  bool get isFinished =>
      this == delivered || this == cancelled || this == rejectedByTransporter;

  bool get isActive => !isFinished;

  /// Customers may cancel only before goods are loaded.
  bool get canCustomerCancel =>
      this == requested ||
      this == assigned ||
      this == confirmed ||
      this == approachingPickup;
}

enum PaymentMethod {
  payOnDelivery('Pay on delivery (Cash / UPI to driver)'),
  online('Online payment (UPI, card, net banking)');

  const PaymentMethod(this.label);
  final String label;
}

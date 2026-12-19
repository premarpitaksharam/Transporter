/// Pricing for one vehicle category. Set by the administrator; the mobile
/// app never decides these numbers.
class FareRule {
  const FareRule({
    required this.vehicleCategoryId,
    required this.baseFare,
    required this.includedKm,
    required this.perKmRate,
    required this.minimumFare,
    required this.loadingChargePerPoint,
    required this.specialHandlingCharge,
    required this.extraStopCharge,
  });

  final String vehicleCategoryId;

  /// Fixed charge covering the first [includedKm] kilometres.
  final double baseFare;
  final double includedKm;

  /// Charged for every km beyond [includedKm].
  final double perKmRate;
  final double minimumFare;

  /// Loading OR unloading help, charged once at pickup and once at drop.
  final double loadingChargePerPoint;
  final double specialHandlingCharge;
  final double extraStopCharge;
}

/// One line on the fare breakdown, e.g. "Distance charge (42 km × ₹28)".
class FareLine {
  const FareLine({required this.label, required this.amount, this.note});

  final String label;
  final double amount;

  /// Optional small print, e.g. "Estimated – actual tolls may vary".
  final String? note;
}

/// The complete price shown to the customer before confirming.
///
/// In the real system this object is produced by the backend, and the
/// booking stores a reference to it so the price cannot be changed later.
class FareBreakdown {
  const FareBreakdown({
    required this.quoteId,
    required this.vehicleCategoryId,
    required this.distanceKm,
    required this.lines,
    required this.subtotal,
    required this.taxLabel,
    required this.tax,
    required this.total,
    required this.transporterPayout,
    required this.calculatedAt,
    required this.isDistanceEstimated,
  });

  final String quoteId;
  final String vehicleCategoryId;
  final double distanceKm;
  final List<FareLine> lines;
  final double subtotal;
  final String taxLabel;
  final double tax;
  final double total;

  /// What the transporter receives for the trip. Fixed: no negotiation.
  final double transporterPayout;
  final DateTime calculatedAt;

  /// True while distance comes from our straight-line estimate instead of
  /// Google Maps road distance.
  final bool isDistanceEstimated;
}

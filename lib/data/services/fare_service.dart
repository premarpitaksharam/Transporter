import '../../core/utils/geo_utils.dart';
import '../../core/utils/id_generator.dart';
import '../mock/mock_fare_rules.dart';
import '../models/cargo_item.dart';
import '../models/fare.dart';
import '../models/place.dart';
import '../models/vehicle_category.dart';

/// Everything the server needs to price a trip.
class FareRequest {
  const FareRequest({
    required this.vehicle,
    required this.pickup,
    required this.destination,
    required this.stops,
    required this.items,
    required this.needsLoadingHelp,
    required this.needsUnloadingHelp,
  });

  final VehicleCategory vehicle;
  final Place pickup;
  final Place destination;
  final List<Place> stops;
  final List<CargoItem> items;
  final bool needsLoadingHelp;
  final bool needsUnloadingHelp;
}

/// Prices a trip.
///
/// BUSINESS RULE: prices are decided by the backend, never by the app.
/// The screens only call [quote] and display whatever comes back.
/// `SupabaseFareService` calls the database function `calculate_fare`, which
/// reads `fare_rules` and stores the quote, so nobody can alter the price.
abstract class FareService {
  Future<FareBreakdown> quote(FareRequest request);
}

/// ⚠️ MOCK — runs the pricing formula ON THE PHONE to simulate the server.
///
/// It uses sample rates from `mock_fare_rules.dart` and an ESTIMATED
/// straight-line distance. Its only purpose is to show the full flow.
/// It must be replaced by the backend version before launch.
class MockFareService implements FareService {
  @override
  Future<FareBreakdown> quote(FareRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));

    final rule = mockFareRules.firstWhere(
      (r) => r.vehicleCategoryId == request.vehicle.id,
    );

    // 1. Distance: pickup → each stop in order → destination.
    final route = [request.pickup, ...request.stops, request.destination];
    var km = 0.0;
    for (var i = 0; i < route.length - 1; i++) {
      km += GeoUtils.estimatedRoadKm(
        route[i].lat,
        route[i].lng,
        route[i + 1].lat,
        route[i + 1].lng,
      );
    }
    // Even a trip inside one area needs at least 1 km of driving.
    if (km < 1) km = 1;
    km = double.parse(km.toStringAsFixed(1));

    // 2. Formula: Base fare + Distance fare + Additional service charges.
    final lines = <FareLine>[];

    lines.add(FareLine(
      label: 'Base fare (includes first ${rule.includedKm.toStringAsFixed(0)} km)',
      amount: rule.baseFare,
    ));

    final chargeableKm = (km - rule.includedKm).clamp(0, double.infinity);
    if (chargeableKm > 0) {
      lines.add(FareLine(
        label:
            'Distance charge (${chargeableKm.toStringAsFixed(1)} km × ₹${rule.perKmRate.toStringAsFixed(0)})',
        amount: (chargeableKm * rule.perKmRate).roundToDouble(),
      ));
    }

    if (request.needsLoadingHelp) {
      lines.add(FareLine(
        label: 'Loading assistance at pickup',
        amount: rule.loadingChargePerPoint,
      ));
    }
    if (request.needsUnloadingHelp) {
      lines.add(FareLine(
        label: 'Unloading assistance at destination',
        amount: rule.loadingChargePerPoint,
      ));
    }

    final needsSpecial =
        request.items.any((i) => i.goodsType.needsSpecialHandling);
    if (needsSpecial) {
      lines.add(FareLine(
        label: 'Special handling (fragile / machinery / electronics)',
        amount: rule.specialHandlingCharge,
      ));
    }

    if (request.stops.isNotEmpty) {
      lines.add(FareLine(
        label: 'Additional stops (${request.stops.length} × ₹${rule.extraStopCharge.toStringAsFixed(0)})',
        amount: rule.extraStopCharge * request.stops.length,
      ));
    }

    if (km > MockPlatformSettings.tollFreeKm) {
      lines.add(FareLine(
        label: 'Tolls & state charges (estimated)',
        amount: (km * MockPlatformSettings.tollPerKm).roundToDouble(),
        note: 'Estimate. Phase 2 will use actual toll data for the route.',
      ));
    }

    var subtotal = lines.fold<double>(0, (sum, l) => sum + l.amount);
    if (subtotal < rule.minimumFare) {
      lines.add(FareLine(
        label: 'Minimum fare adjustment',
        amount: rule.minimumFare - subtotal,
      ));
      subtotal = rule.minimumFare;
    }

    final tax = (subtotal * MockPlatformSettings.taxRate).roundToDouble();
    final total = subtotal + tax;
    final payout =
        (subtotal * (1 - MockPlatformSettings.commissionRate)).roundToDouble();

    return FareBreakdown(
      quoteId: IdGenerator.uuid(),
      vehicleCategoryId: request.vehicle.id,
      distanceKm: km,
      lines: lines,
      subtotal: subtotal,
      taxLabel: MockPlatformSettings.taxLabel,
      tax: tax,
      total: total,
      transporterPayout: payout,
      calculatedAt: DateTime.now(),
      isDistanceEstimated: true,
    );
  }
}

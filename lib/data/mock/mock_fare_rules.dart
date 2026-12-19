// ┌──────────────────────────────────────────────────────────────────────┐
// │ MOCK DATA — Phase 1 only.                                            │
// │ Sample prices for demonstrating the fare breakdown. They are NOT     │
// │ market rates. In Phase 2 they live in the `fare_rules` table, are    │
// │ edited by the administrator, and are applied by a backend function — │
// │ never by the mobile app.                                             │
// └──────────────────────────────────────────────────────────────────────┘

import '../models/fare.dart';

const List<FareRule> mockFareRules = [
  FareRule(vehicleCategoryId: 'veh-3w', baseFare: 250, includedKm: 3, perKmRate: 16, minimumFare: 250, loadingChargePerPoint: 150, specialHandlingCharge: 100, extraStopCharge: 60),
  FareRule(vehicleCategoryId: 'veh-mini-open', baseFare: 350, includedKm: 3, perKmRate: 20, minimumFare: 350, loadingChargePerPoint: 200, specialHandlingCharge: 150, extraStopCharge: 80),
  FareRule(vehicleCategoryId: 'veh-mini-closed', baseFare: 400, includedKm: 3, perKmRate: 22, minimumFare: 400, loadingChargePerPoint: 200, specialHandlingCharge: 150, extraStopCharge: 80),
  FareRule(vehicleCategoryId: 'veh-pickup', baseFare: 550, includedKm: 3, perKmRate: 26, minimumFare: 550, loadingChargePerPoint: 300, specialHandlingCharge: 200, extraStopCharge: 100),
  FareRule(vehicleCategoryId: 'veh-14ft-closed', baseFare: 1200, includedKm: 5, perKmRate: 38, minimumFare: 1200, loadingChargePerPoint: 600, specialHandlingCharge: 400, extraStopCharge: 200),
  FareRule(vehicleCategoryId: 'veh-14ft-open', baseFare: 1100, includedKm: 5, perKmRate: 36, minimumFare: 1100, loadingChargePerPoint: 600, specialHandlingCharge: 400, extraStopCharge: 200),
  FareRule(vehicleCategoryId: 'veh-19ft-closed', baseFare: 2200, includedKm: 5, perKmRate: 52, minimumFare: 2200, loadingChargePerPoint: 900, specialHandlingCharge: 600, extraStopCharge: 300),
  FareRule(vehicleCategoryId: 'veh-22ft-open', baseFare: 2800, includedKm: 5, perKmRate: 62, minimumFare: 2800, loadingChargePerPoint: 1200, specialHandlingCharge: 800, extraStopCharge: 400),
  FareRule(vehicleCategoryId: 'veh-32ft-closed', baseFare: 4500, includedKm: 10, perKmRate: 78, minimumFare: 4500, loadingChargePerPoint: 1800, specialHandlingCharge: 1200, extraStopCharge: 500),
  FareRule(vehicleCategoryId: 'veh-flatbed-40ft', baseFare: 6500, includedKm: 10, perKmRate: 95, minimumFare: 6500, loadingChargePerPoint: 2500, specialHandlingCharge: 2000, extraStopCharge: 700),
];

/// Platform settings that the admin will control in Phase 3.
class MockPlatformSettings {
  MockPlatformSettings._();

  /// Platform commission deducted from the transporter payout.
  static const double commissionRate = 0.10;

  /// Tax shown on the customer fare. SAMPLE ONLY — the correct GST
  /// treatment for goods transport (GTA) must be confirmed with a
  /// chartered accountant before launch.
  static const double taxRate = 0.05;
  static const String taxLabel = 'GST (5% – sample rate)';

  /// Rough toll estimate per km for trips longer than [tollFreeKm].
  /// Phase 2 replaces this with real toll data from the route API.
  static const double tollPerKm = 2.5;
  static const double tollFreeKm = 40;
}

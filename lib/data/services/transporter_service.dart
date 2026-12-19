import 'package:flutter/foundation.dart';

import '../mock/mock_transporters.dart';
import '../models/app_user.dart';
import '../models/place.dart';
import '../models/transporter_listing.dart';

/// Transporters and their vehicles.
///
/// It is a [ChangeNotifier] so screens rebuild automatically when, for
/// example, a transporter goes online/offline.
abstract class TransporterService extends ChangeNotifier {
  /// Called after login / logout / returning to the app. The mock needs none.
  Future<void> start(AppUser user) async {}
  void stop() {}
  Future<void> refresh() async {}

  /// False until the vehicles have been loaded from the server.
  bool get isLoaded => true;

  /// All vehicles owned by one transporter profile.
  List<TransporterListing> listingsFor(String transporterProfileId);

  TransporterListing? listingById(String id);

  bool isOnline(String transporterProfileId);
  Future<void> setOnline(String transporterProfileId, bool online);

  /// Vehicles that pass every rule for this trip (except "already booked",
  /// which the BookingService checks because it knows the bookings).
  List<TransporterListing> eligibleListings({
    required String vehicleCategoryId,
    required Place pickup,
    required Place destination,
    required DateTime pickupDate,
  });
}

/// ⚠️ MOCK — fictional transporters held in memory.
/// The FILTER RULES, however, are real. The database has the same rules in
/// `private.eligible_vehicles` (supabase/migrations).
class MockTransporterService extends TransporterService {
  MockTransporterService() : _listings = List.of(mockTransporterListings);

  final List<TransporterListing> _listings;

  @override
  List<TransporterListing> listingsFor(String transporterProfileId) =>
      _listings
          .where((l) => l.transporterProfileId == transporterProfileId)
          .toList();

  @override
  TransporterListing? listingById(String id) {
    for (final l in _listings) {
      if (l.id == id) return l;
    }
    return null;
  }

  @override
  bool isOnline(String transporterProfileId) => _listings.any(
        (l) => l.transporterProfileId == transporterProfileId && l.isOnline,
      );

  @override
  Future<void> setOnline(String transporterProfileId, bool online) async {
    for (var i = 0; i < _listings.length; i++) {
      if (_listings[i].transporterProfileId == transporterProfileId) {
        _listings[i] = _listings[i].copyWith(isOnline: online);
      }
    }
    notifyListeners();
  }

  @override
  List<TransporterListing> eligibleListings({
    required String vehicleCategoryId,
    required Place pickup,
    required Place destination,
    required DateTime pickupDate,
  }) {
    return _listings.where((l) {
      return l.vehicleCategoryId == vehicleCategoryId && // suitable vehicle
          l.isVerified && // transporter KYC approved
          l.documentsValid && // RC, permit, insurance … valid
          l.isVehicleApproved && // vehicle approved by admin
          l.isOnline && // marked themselves available
          l.serviceCities.contains(pickup.city) && // serves the route
          l.serviceCities.contains(destination.city) &&
          !l.unavailableWeekdays.contains(pickupDate.weekday); // works that day
    }).toList();
  }
}

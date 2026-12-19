import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/place.dart';
import '../models/transporter_listing.dart';
import '../services/transporter_service.dart';
import 'json_mappers.dart';
import 'server_call.dart';

/// The signed-in transporter's own vehicles and online switch.
class SupabaseTransporterService extends TransporterService {
  SupabaseTransporterService(this._client);
  final SupabaseClient _client;

  String? _userId;
  List<TransporterListing> _vehicles = const [];

  @override
  bool isLoaded = false;

  @override
  Future<void> start(AppUser user) async {
    if (user.role != UserRole.transporter) return;
    _userId = user.id;
    await refresh();
  }

  @override
  void stop() {
    _userId = null;
    _vehicles = const [];
    isLoaded = false;
    notifyListeners();
  }

  @override
  Future<void> refresh() async {
    final userId = _userId;
    if (userId == null) return;
    final vehicles = await serverCall(() async {
      final json = await _client.rpc<dynamic>('my_vehicles');
      return jsonList(json).map(listingFromJson).toList();
    });
    if (_userId != userId) return; // logged out while loading
    _vehicles = vehicles;
    isLoaded = true;
    notifyListeners();
  }

  @override
  List<TransporterListing> listingsFor(String transporterProfileId) => _vehicles
      .where((v) => v.transporterProfileId == transporterProfileId)
      .toList();

  @override
  TransporterListing? listingById(String id) =>
      _vehicles.where((v) => v.id == id).firstOrNull;

  @override
  bool isOnline(String transporterProfileId) =>
      listingsFor(transporterProfileId).any((v) => v.isOnline);

  @override
  Future<void> setOnline(String transporterProfileId, bool online) async {
    await serverCall(() =>
        _client.rpc<dynamic>('set_online', params: {'p_online': online}));
    await refresh();
  }

  /// Matching needs every transporter's data, which a phone must not have.
  /// The server does it: see `SupabaseBookingService.findAvailableTransporters`.
  @override
  List<TransporterListing> eligibleListings({
    required String vehicleCategoryId,
    required Place pickup,
    required Place destination,
    required DateTime pickupDate,
  }) =>
      throw UnsupportedError('Matching runs on the server');
}

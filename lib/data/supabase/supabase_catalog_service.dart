import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/place.dart';
import '../models/vehicle_category.dart';
import '../services/catalog_service.dart';
import 'json_mappers.dart';
import 'server_call.dart';

/// Vehicle types and locations from the database.
class SupabaseCatalogService implements CatalogService {
  SupabaseCatalogService(this._client);
  final SupabaseClient _client;

  List<VehicleCategory> _all = const [];

  @override
  List<VehicleCategory> vehicleCategories = const [];

  @override
  List<Place> places = const [];

  @override
  Future<void> load() => serverCall(() async {
        final categories = await _client.from('vehicle_categories').select();
        final placeRows = await _client.from('places').select().order('id');
        _all = categories.map(categoryFromJson).toList();
        vehicleCategories = [
          for (final c in categories)
            if (c['is_active'] == true) categoryFromJson(c),
        ];
        places = placeRows.map(placeFromJson).toList();
      });

  @override
  VehicleCategory? categoryById(String id) =>
      _all.where((c) => c.id == id).firstOrNull;
}

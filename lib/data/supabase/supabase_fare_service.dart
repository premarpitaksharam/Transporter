import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/fare.dart';
import '../services/fare_service.dart';
import 'json_mappers.dart';
import 'server_call.dart';

/// Asks the database function `calculate_fare` for the price. The server
/// stores the quote, and a booking can only be made from a stored quote.
class SupabaseFareService implements FareService {
  SupabaseFareService(this._client);
  final SupabaseClient _client;

  @override
  Future<FareBreakdown> quote(FareRequest r) => serverCall(() async {
        final json = await _client.rpc<dynamic>('calculate_fare', params: {
          'p': {
            'vehicle_category_id': r.vehicle.id,
            'pickup': placeToJson(r.pickup),
            'destination': placeToJson(r.destination),
            'stops': r.stops.map(placeToJson).toList(),
            'items': r.items.map(itemToJson).toList(),
            'needs_loading_help': r.needsLoadingHelp,
            'needs_unloading_help': r.needsUnloadingHelp,
          },
        });
        return fareFromJson(json as Json);
      });
}

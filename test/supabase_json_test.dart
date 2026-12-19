import 'package:flutter_test/flutter_test.dart';
import 'package:transporter/data/models/cargo_item.dart';
import 'package:transporter/data/models/enums.dart';
import 'package:transporter/data/supabase/json_mappers.dart';

/// A booking in the shape returned by the database function `my_bookings`.
Json sampleBooking() => {
      'id': 'b1',
      'booking_number': 'TRB-100001',
      'customer_id': 'c1',
      'customer_name': 'Priya',
      'customer_phone': '9876543210',
      'items': [itemToJson(_tv)],
      'pickup': _place('Kothrud'),
      'destination': _place('Hinjewadi'),
      'stops': <Object>[],
      'pickup_date': '2030-01-07',
      'pickup_hour': 10,
      'pickup_minute': 30,
      'needs_loading_help': true,
      'needs_unloading_help': false,
      'vehicle_category': {
        'id': 'veh', 'name': 'Mini', 'description': '', 'body_type': 'closed',
        'payload_kg': 750, 'length_m': 2.2, 'width_m': 1.4, 'height_m': 1.5,
        'size_class': 1, 'typical_use': '', 'is_active': true,
      },
      'listing': {
        'id': 'v1', 'transporter_profile_id': 't1', 'transporter_name': 'Ganesh',
        'transporter_type': 'fleet', 'vehicle_category_id': 'veh',
        'registration_number': 'MH 12 •• 4321', 'vehicle_model': 'Mini',
        'driver_name': '', 'rating': 0, 'trips_completed': 0,
        'is_verified': true, 'documents_valid': true,
        'is_vehicle_approved': true, 'is_online': true,
        'service_cities': ['Pune'], 'minutes_away': 18,
        'unavailable_weekdays': [7],
      },
      'fare': {
        'quote_id': 'q1', 'vehicle_category_id': 'veh', 'distance_km': 15.4,
        'lines': [
          {'label': 'Base fare', 'amount': 400},
        ],
        'subtotal': 400, 'tax_label': 'GST', 'tax': 20, 'total': 420,
        'transporter_payout': 360, 'calculated_at': '2030-01-01T10:00:00+00:00',
        'is_distance_estimated': true,
      },
      'payment_method': 'payOnDelivery',
      'created_at': '2030-01-01T10:00:00+00:00',
      'history': [
        {'status': 'requested', 'at': '2030-01-01T10:00:00+00:00', 'by': 'customer', 'note': null},
        {'status': 'assigned', 'at': '2030-01-01T10:00:00+00:00', 'by': 'system', 'note': null},
      ],
      'photos': [
        {'kind': 'loading', 'path': 'b1/a.jpg'},
        {'kind': 'delivery', 'path': 'b1/b.jpg'},
      ],
    };

Json _place(String name) => {
      'id': name, 'name': name, 'address': name, 'city': 'Pune',
      'lat': 18.5, 'lng': 73.8, 'details': '2nd floor',
    };

const _tv = CargoItem(
  id: 'i1', name: 'TV', category: 'Electronics',
  goodsType: GoodsType.electronics, quantity: 6,
  length: 120, width: 20, height: 75, lengthUnit: LengthUnit.cm,
  weightPerItem: 18.5, weightUnit: WeightUnit.kg,
);

void main() {
  test('a booking from the server becomes a Booking', () {
    final b = bookingFromJson(sampleBooking(), photoUrls: {
      'b1/a.jpg': 'https://x/a',
      'b1/b.jpg': 'https://x/b',
    });
    expect(b.status, BookingStatus.assigned);
    expect(b.pickupDate, DateTime(2030, 1, 7)); // no time-zone shift
    expect(b.fare.total, 420);
    expect(b.listing.maskedRegistration, 'MH 12 •• 4321');
    expect(b.loadingPhotoPaths, ['https://x/a']);
    expect(b.deliveryProofPaths, ['https://x/b']);
  });

  test('cargo survives the trip to the server and back', () {
    final back = itemFromJson(itemToJson(_tv));
    expect(back.totalWeightKg, _tv.totalWeightKg);
    expect(back.totalVolumeM3, _tv.totalVolumeM3);
    expect(back.goodsType, _tv.goodsType);
  });
}

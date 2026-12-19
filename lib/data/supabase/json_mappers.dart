import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/cargo_item.dart';
import '../models/enums.dart';
import '../models/fare.dart';
import '../models/place.dart';
import '../models/transporter_listing.dart';
import '../models/vehicle_category.dart';

/// Converts between the database's JSON and the app's model classes.
/// Keeping this in one file means the models know nothing about Supabase.

typedef Json = Map<String, dynamic>;

double _d(Object? v) => (v as num).toDouble();
DateTime _time(Object? v) => DateTime.parse(v as String).toLocal();
List<Json> jsonList(Object? v) => (v as List).cast<Json>();

// ── Users ─────────────────────────────────────────────────────────────────

AppUser userFromJson(Json j) => AppUser(
      id: j['id'] as String,
      phone: j['phone'] as String,
      name: j['name'] as String,
      role: UserRole.values.byName(j['role'] as String),
      email: j['email'] as String?,
      customerType: j['customer_type'] == null
          ? null
          : CustomerType.values.byName(j['customer_type'] as String),
      businessName: j['business_name'] as String?,
      gstin: j['gstin'] as String?,
      transporterType: j['transporter_type'] == null
          ? null
          : TransporterType.values.byName(j['transporter_type'] as String),
      companyName: j['company_name'] as String?,
      pan: j['pan'] as String?,
      city: j['city'] as String?,
      transporterProfileId: j['transporter_profile_id'] as String?,
    );

/// IDs and the phone number are left out: the server decides those.
Json registrationToJson(AppUser u) => {
      'name': u.name,
      'email': u.email,
      'role': u.role.name,
      'customer_type': u.customerType?.name,
      'business_name': u.businessName,
      'gstin': u.gstin,
      'transporter_type': u.transporterType?.name,
      'company_name': u.companyName,
      'pan': u.pan,
      'city': u.city,
    };

// ── Catalogue ─────────────────────────────────────────────────────────────

VehicleCategory categoryFromJson(Json j) => VehicleCategory(
      id: j['id'] as String,
      name: j['name'] as String,
      description: j['description'] as String,
      bodyType: VehicleBodyType.values.byName(j['body_type'] as String),
      payloadKg: _d(j['payload_kg']),
      lengthM: _d(j['length_m']),
      widthM: _d(j['width_m']),
      heightM: _d(j['height_m']),
      sizeClass: j['size_class'] as int,
      typicalUse: j['typical_use'] as String,
    );

Place placeFromJson(Json j) => Place(
      id: j['id'] as String,
      name: j['name'] as String,
      address: j['address'] as String,
      city: j['city'] as String,
      lat: _d(j['lat']),
      lng: _d(j['lng']),
      details: j['details'] as String? ?? '',
    );

/// Only the ID and the customer's note: the server has the coordinates.
Json placeToJson(Place p) => {'id': p.id, 'details': p.details};

TransporterListing listingFromJson(Json j) => TransporterListing(
      id: j['id'] as String,
      transporterProfileId: j['transporter_profile_id'] as String,
      transporterName: j['transporter_name'] as String,
      transporterType:
          TransporterType.values.byName(j['transporter_type'] as String),
      vehicleCategoryId: j['vehicle_category_id'] as String,
      registrationNumber: j['registration_number'] as String,
      vehicleModel: j['vehicle_model'] as String,
      driverName: j['driver_name'] as String,
      rating: _d(j['rating']),
      tripsCompleted: j['trips_completed'] as int,
      isVerified: j['is_verified'] as bool,
      documentsValid: j['documents_valid'] as bool,
      isVehicleApproved: j['is_vehicle_approved'] as bool,
      isOnline: j['is_online'] as bool,
      serviceCities: (j['service_cities'] as List).cast<String>(),
      minutesAway: j['minutes_away'] as int,
      unavailableWeekdays: (j['unavailable_weekdays'] as List).cast<int>(),
    );

// ── Cargo and fares ───────────────────────────────────────────────────────

CargoItem itemFromJson(Json j) => CargoItem(
      id: j['id'] as String? ?? '',
      name: j['name'] as String,
      category: j['category'] as String? ?? '',
      goodsType: GoodsType.values.byName(j['goods_type'] as String),
      quantity: j['quantity'] as int,
      length: _d(j['length']),
      width: _d(j['width']),
      height: _d(j['height']),
      lengthUnit: LengthUnit.values.byName(j['length_unit'] as String),
      weightPerItem: _d(j['weight_per_item']),
      weightUnit: WeightUnit.values.byName(j['weight_unit'] as String),
    );

Json itemToJson(CargoItem i) => {
      'id': i.id,
      'name': i.name,
      'category': i.category,
      'goods_type': i.goodsType.name,
      'quantity': i.quantity,
      'length': i.length,
      'width': i.width,
      'height': i.height,
      'length_unit': i.lengthUnit.name,
      'weight_per_item': i.weightPerItem,
      'weight_unit': i.weightUnit.name,
    };

FareBreakdown fareFromJson(Json j) => FareBreakdown(
      quoteId: j['quote_id'] as String,
      vehicleCategoryId: j['vehicle_category_id'] as String,
      distanceKm: _d(j['distance_km']),
      lines: [
        for (final l in jsonList(j['lines']))
          FareLine(
            label: l['label'] as String,
            amount: _d(l['amount']),
            note: l['note'] as String?,
          ),
      ],
      subtotal: _d(j['subtotal']),
      taxLabel: j['tax_label'] as String,
      tax: _d(j['tax']),
      total: _d(j['total']),
      transporterPayout: _d(j['transporter_payout']),
      calculatedAt: _time(j['calculated_at']),
      isDistanceEstimated: j['is_distance_estimated'] as bool,
    );

// ── Bookings ──────────────────────────────────────────────────────────────

/// [photoUrls] maps a storage path to a temporary link that can be shown.
Booking bookingFromJson(Json j, {Map<String, String> photoUrls = const {}}) {
  final booking = Booking(
    id: j['id'] as String,
    bookingNumber: j['booking_number'] as String,
    customerId: j['customer_id'] as String,
    customerName: j['customer_name'] as String,
    customerPhone: j['customer_phone'] as String,
    items: [for (final i in jsonList(j['items'])) itemFromJson(i)],
    pickup: placeFromJson(j['pickup'] as Json),
    destination: placeFromJson(j['destination'] as Json),
    stops: [for (final s in jsonList(j['stops'])) placeFromJson(s)],
    // A plain date such as "2026-12-20": no time-zone conversion.
    pickupDate: DateTime.parse(j['pickup_date'] as String),
    pickupHour: j['pickup_hour'] as int,
    pickupMinute: j['pickup_minute'] as int,
    needsLoadingHelp: j['needs_loading_help'] as bool,
    needsUnloadingHelp: j['needs_unloading_help'] as bool,
    vehicle: categoryFromJson(j['vehicle_category'] as Json),
    listing: listingFromJson(j['listing'] as Json),
    fare: fareFromJson(j['fare'] as Json),
    paymentMethod: PaymentMethod.values.byName(j['payment_method'] as String),
    createdAt: _time(j['created_at']),
    history: [
      for (final e in jsonList(j['history']))
        BookingEvent(
          status: BookingStatus.values.byName(e['status'] as String),
          at: _time(e['at']),
          by: e['by'] as String,
          note: e['note'] as String?,
        ),
    ],
  );
  for (final photo in jsonList(j['photos'])) {
    final url = photoUrls[photo['path']];
    if (url == null) continue;
    (photo['kind'] == 'loading'
            ? booking.loadingPhotoPaths
            : booking.deliveryProofPaths)
        .add(url);
  }
  return booking;
}

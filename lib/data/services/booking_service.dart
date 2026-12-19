import 'package:flutter/foundation.dart';

import '../../core/utils/id_generator.dart';
import '../mock/mock_places.dart';
import '../mock/mock_vehicle_categories.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/cargo_item.dart';
import '../models/enums.dart';
import '../models/fare.dart';
import '../models/place.dart';
import '../models/transporter_listing.dart';
import '../models/vehicle_category.dart';
import 'transporter_service.dart';

/// Thrown when a booking action is not allowed. The message is shown to
/// the user as-is.
class BookingException implements Exception {
  const BookingException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Everything needed to create a booking.
class NewBookingRequest {
  const NewBookingRequest({
    required this.customer,
    required this.items,
    required this.pickup,
    required this.destination,
    required this.stops,
    required this.pickupDate,
    required this.pickupHour,
    required this.pickupMinute,
    required this.needsLoadingHelp,
    required this.needsUnloadingHelp,
    required this.vehicle,
    required this.listing,
    required this.fare,
    required this.paymentMethod,
  });

  final AppUser customer;
  final List<CargoItem> items;
  final Place pickup;
  final Place destination;
  final List<Place> stops;
  final DateTime pickupDate;
  final int pickupHour;
  final int pickupMinute;
  final bool needsLoadingHelp;
  final bool needsUnloadingHelp;
  final VehicleCategory vehicle;
  final TransporterListing listing;
  final FareBreakdown fare;
  final PaymentMethod paymentMethod;
}

/// Matching, booking creation and booking status changes.
///
/// Customer, transporter (and later the admin) all read bookings from here,
/// so status stays synchronised. Screens listen to it and rebuild when
/// anything changes. `SupabaseBookingService` does the same across devices
/// via Supabase Realtime.
abstract class BookingService extends ChangeNotifier {
  /// Called after login / logout / returning to the app. The mock needs none.
  Future<void> start(AppUser user) async {}
  void stop() {}
  Future<void> refresh() async {}

  Future<List<TransporterListing>> findAvailableTransporters({
    required VehicleCategory vehicle,
    required Place pickup,
    required Place destination,
    required DateTime pickupDate,
  });

  Future<Booking> createBooking(NewBookingRequest request);

  List<Booking> bookingsForCustomer(String customerId);
  List<Booking> bookingsForTransporter(String transporterProfileId);
  Booking? bookingById(String id);

  Future<void> acceptBooking(String bookingId);
  Future<void> rejectBooking(String bookingId, String reason);
  Future<void> cancelBooking(String bookingId, String reason);

  /// Moves a confirmed trip to its next stage.
  Future<void> advanceTrip(String bookingId, {List<String> photoPaths});
}

/// ⚠️ MOCK — bookings are kept in the phone's memory only.
/// They are lost when the app restarts and are not visible on other phones.
/// The RULES (availability checks, allowed status changes, history log) are
/// also enforced by the database functions in `supabase/migrations/`.
class MockBookingService extends BookingService {
  MockBookingService(this._transporters) {
    _addSampleBookings();
  }

  final TransporterService _transporters;
  final List<Booking> _bookings = [];

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// A vehicle already committed to an active trip on that day is busy.
  bool _isListingBusy(String listingId, DateTime date) => _bookings.any(
        (b) =>
            b.listing.id == listingId &&
            b.status.isActive &&
            _isSameDay(b.pickupDate, date),
      );

  @override
  Future<List<TransporterListing>> findAvailableTransporters({
    required VehicleCategory vehicle,
    required Place pickup,
    required Place destination,
    required DateTime pickupDate,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final list = _transporters
        .eligibleListings(
          vehicleCategoryId: vehicle.id,
          pickup: pickup,
          destination: destination,
          pickupDate: pickupDate,
        )
        .where((l) => !_isListingBusy(l.id, pickupDate))
        .toList()
      ..sort((a, b) => a.minutesAway.compareTo(b.minutesAway));
    return list;
  }

  @override
  Future<Booking> createBooking(NewBookingRequest r) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));

    // Business rule: check availability again right before confirming,
    // because another customer may have booked the vehicle meanwhile.
    final stillEligible = _transporters
        .eligibleListings(
          vehicleCategoryId: r.vehicle.id,
          pickup: r.pickup,
          destination: r.destination,
          pickupDate: r.pickupDate,
        )
        .any((l) => l.id == r.listing.id);
    if (!stillEligible || _isListingBusy(r.listing.id, r.pickupDate)) {
      throw const BookingException(
        'Sorry, this vehicle is no longer available. Please choose another.',
      );
    }

    final now = DateTime.now();
    final booking = Booking(
      id: IdGenerator.uuid(),
      bookingNumber: IdGenerator.bookingNumber(),
      customerId: r.customer.id,
      customerName: r.customer.displayName,
      customerPhone: r.customer.phone,
      items: List.unmodifiable(r.items),
      pickup: r.pickup,
      destination: r.destination,
      stops: List.unmodifiable(r.stops),
      pickupDate: r.pickupDate,
      pickupHour: r.pickupHour,
      pickupMinute: r.pickupMinute,
      needsLoadingHelp: r.needsLoadingHelp,
      needsUnloadingHelp: r.needsUnloadingHelp,
      vehicle: r.vehicle,
      listing: r.listing,
      fare: r.fare,
      paymentMethod: r.paymentMethod,
      createdAt: now,
      history: [
        BookingEvent(status: BookingStatus.requested, at: now, by: 'customer'),
        // The customer picked a specific vehicle, so the system assigns it
        // immediately. The transporter must still accept.
        BookingEvent(status: BookingStatus.assigned, at: now, by: 'system'),
      ],
    );
    _bookings.insert(0, booking);
    notifyListeners();
    return booking;
  }

  @override
  List<Booking> bookingsForCustomer(String customerId) =>
      _bookings.where((b) => b.customerId == customerId).toList();

  @override
  List<Booking> bookingsForTransporter(String transporterProfileId) =>
      _bookings
          .where((b) => b.listing.transporterProfileId == transporterProfileId)
          .toList();

  @override
  Booking? bookingById(String id) {
    for (final b in _bookings) {
      if (b.id == id) return b;
    }
    return null;
  }

  Booking _get(String id) {
    final b = bookingById(id);
    if (b == null) throw const BookingException('Booking not found.');
    return b;
  }

  void _record(Booking b, BookingStatus s, String by, [String? note]) {
    b.addEvent(BookingEvent(status: s, at: DateTime.now(), by: by, note: note));
    notifyListeners();
  }

  @override
  Future<void> acceptBooking(String bookingId) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final b = _get(bookingId);
    if (b.status != BookingStatus.assigned) {
      throw const BookingException('This request can no longer be accepted.');
    }
    _record(b, BookingStatus.confirmed, 'transporter',
        'Accepted at the fixed fare');
  }

  @override
  Future<void> rejectBooking(String bookingId, String reason) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final b = _get(bookingId);
    if (b.status != BookingStatus.assigned) {
      throw const BookingException('This request can no longer be declined.');
    }
    _record(b, BookingStatus.rejectedByTransporter, 'transporter', reason);
  }

  @override
  Future<void> cancelBooking(String bookingId, String reason) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final b = _get(bookingId);
    if (!b.status.canCustomerCancel) {
      throw const BookingException(
        'Bookings cannot be cancelled after goods are loaded.',
      );
    }
    _record(b, BookingStatus.cancelled, 'customer', reason);
  }

  @override
  Future<void> advanceTrip(
    String bookingId, {
    List<String> photoPaths = const [],
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final b = _get(bookingId);
    const nextStage = {
      BookingStatus.confirmed: BookingStatus.approachingPickup,
      BookingStatus.approachingPickup: BookingStatus.loaded,
      BookingStatus.loaded: BookingStatus.inTransit,
      BookingStatus.inTransit: BookingStatus.reachedDestination,
      BookingStatus.reachedDestination: BookingStatus.delivered,
    };
    final next = nextStage[b.status];
    if (next == null) {
      throw const BookingException('This trip cannot move to a next stage.');
    }
    if (next == BookingStatus.loaded) b.loadingPhotoPaths.addAll(photoPaths);
    if (next == BookingStatus.delivered) b.deliveryProofPaths.addAll(photoPaths);
    _record(b, next, 'transporter');
  }

  // ── Sample data so the transporter dashboard is not empty ────────────────

  void _addSampleBookings() {
    final now = DateTime.now();

    Booking sample({
      required String listingId,
      required String number,
      required Place from,
      required Place to,
      required DateTime date,
      required double km,
      required double subtotal,
      required List<BookingEvent> history,
      required String goods,
    }) {
      final listing = _transporters.listingById(listingId)!;
      final vehicle = mockVehicleCategories
          .firstWhere((v) => v.id == listing.vehicleCategoryId);
      final tax = (subtotal * 0.05).roundToDouble();
      return Booking(
        id: IdGenerator.uuid(),
        bookingNumber: number,
        customerId: 'sample-customer',
        customerName: 'Sample customer (demo data)',
        customerPhone: '9000000000',
        items: [
          CargoItem(
            id: IdGenerator.uuid(),
            name: goods,
            category: 'Office supplies',
            goodsType: GoodsType.general,
            quantity: 12,
            length: 60,
            width: 40,
            height: 40,
            lengthUnit: LengthUnit.cm,
            weightPerItem: 15,
            weightUnit: WeightUnit.kg,
          ),
        ],
        pickup: from,
        destination: to,
        stops: const [],
        pickupDate: date,
        pickupHour: 10,
        pickupMinute: 30,
        needsLoadingHelp: true,
        needsUnloadingHelp: false,
        vehicle: vehicle,
        listing: listing,
        fare: FareBreakdown(
          quoteId: IdGenerator.uuid(),
          vehicleCategoryId: vehicle.id,
          distanceKm: km,
          lines: [FareLine(label: 'Trip fare (sample)', amount: subtotal)],
          subtotal: subtotal,
          taxLabel: 'GST (5% – sample rate)',
          tax: tax,
          total: subtotal + tax,
          transporterPayout: (subtotal * 0.9).roundToDouble(),
          calculatedAt: date,
          isDistanceEstimated: true,
        ),
        paymentMethod: PaymentMethod.payOnDelivery,
        createdAt: date,
        history: history,
        isSample: true,
      );
    }

    Place place(String id) => mockPlaces.firstWhere((p) => p.id == id);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final lastWeek = now.subtract(const Duration(days: 6));

    _bookings.addAll([
      // Uses the pickup truck, so the demo fleet's mini truck stays free
      // for customers testing the app.
      sample(
        listingId: 'lst-03',
        number: 'TRB-100231',
        from: place('p-pun-3'),
        to: place('p-pun-1'),
        date: tomorrow,
        km: 14.2,
        subtotal: 1120,
        goods: 'Office files and cartons',
        history: [
          BookingEvent(status: BookingStatus.requested, at: now, by: 'customer'),
          BookingEvent(status: BookingStatus.assigned, at: now, by: 'system'),
        ],
      ),
      sample(
        listingId: 'lst-01',
        number: 'TRB-100198',
        from: place('p-mum-1'),
        to: place('p-mum-2'),
        date: lastWeek,
        km: 31.5,
        subtotal: 1650,
        goods: 'Retail stock cartons',
        history: [
          for (final s in BookingStatus.journey)
            BookingEvent(status: s, at: lastWeek, by: 'system'),
        ],
      ),
    ]);
  }
}

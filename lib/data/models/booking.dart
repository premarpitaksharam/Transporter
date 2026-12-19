import 'cargo_item.dart';
import 'enums.dart';
import 'fare.dart';
import 'place.dart';
import 'transporter_listing.dart';
import 'vehicle_category.dart';

/// One entry in a booking's history: what changed and when.
/// Recording every change is a business rule ("all booking activities
/// must be recorded").
class BookingEvent {
  const BookingEvent({
    required this.status,
    required this.at,
    required this.by,
    this.note,
  });

  final BookingStatus status;
  final DateTime at;

  /// Who caused it: "customer", "transporter", "system".
  final String by;
  final String? note;
}

class Booking {
  Booking({
    required this.id,
    required this.bookingNumber,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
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
    required this.createdAt,
    required this._history,
    this.isSample = false,
  });

  final String id;

  /// Human-friendly reference, e.g. "TRB-482913".
  final String bookingNumber;
  final String customerId;
  final String customerName;
  final String customerPhone;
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
  final DateTime createdAt;

  /// True for the pre-loaded demo bookings (not created by a real user).
  final bool isSample;

  // Photos the transporter takes during the trip (local paths in Phase 1).
  final List<String> loadingPhotoPaths = [];
  final List<String> deliveryProofPaths = [];

  final List<BookingEvent> _history;
  List<BookingEvent> get history => List.unmodifiable(_history);

  BookingStatus get status => _history.last.status;

  /// Only the repository should call this, so every change is recorded.
  void addEvent(BookingEvent event) => _history.add(event);

  DateTime? timeOf(BookingStatus s) {
    for (final e in _history) {
      if (e.status == s) return e.at;
    }
    return null;
  }

  double get totalWeightKg =>
      items.fold(0, (sum, item) => sum + item.totalWeightKg);

  int get totalPieces => items.fold(0, (sum, item) => sum + item.quantity);

  String get goodsSummary {
    if (items.isEmpty) return '';
    final first = items.first.name;
    return items.length == 1 ? first : '$first + ${items.length - 1} more';
  }
}

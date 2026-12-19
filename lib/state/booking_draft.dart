import 'package:flutter/foundation.dart';

import '../data/models/cargo_item.dart';
import '../data/models/enums.dart';
import '../data/models/fare.dart';
import '../data/models/place.dart';
import '../data/models/transporter_listing.dart';
import '../data/models/vehicle_category.dart';

/// Collects the customer's answers while they move through the booking
/// screens. One draft is created when "Book Transport" is pressed and is
/// passed from screen to screen. Nothing is saved to the server until the
/// customer presses "Confirm booking".
class BookingDraft extends ChangeNotifier {
  // Route & schedule
  Place? pickup;
  Place? destination;
  final List<Place> stops = [];
  DateTime? pickupDate;
  int? pickupHour;
  int? pickupMinute;

  // Cargo
  final List<CargoItem> items = [];
  bool needsLoadingHelp = false;
  bool needsUnloadingHelp = false;

  // Choices made later in the flow
  VehicleCategory? vehicle;
  TransporterListing? listing;
  FareBreakdown? fare;
  PaymentMethod paymentMethod = PaymentMethod.payOnDelivery;

  bool get hasRoute => pickup != null && destination != null;
  bool get hasSchedule => pickupDate != null && pickupHour != null;

  void setPickup(Place p) {
    pickup = p;
    _invalidateFromVehicle();
  }

  void setDestination(Place p) {
    destination = p;
    _invalidateFromVehicle();
  }

  void addStop(Place p) {
    stops.add(p);
    _invalidateFare();
  }

  void removeStop(int index) {
    stops.removeAt(index);
    _invalidateFare();
  }

  void setSchedule(DateTime date, int hour, int minute) {
    pickupDate = DateTime(date.year, date.month, date.day);
    pickupHour = hour;
    pickupMinute = minute;
    _invalidateFromVehicle(); // availability depends on the date
  }

  void addItem(CargoItem item) {
    items.add(item);
    _invalidateFromVehicle();
  }

  void replaceItem(int index, CargoItem item) {
    items[index] = item;
    _invalidateFromVehicle();
  }

  void removeItem(int index) {
    items.removeAt(index);
    _invalidateFromVehicle();
  }

  void setLoadingHelp({bool? loading, bool? unloading}) {
    if (loading != null) needsLoadingHelp = loading;
    if (unloading != null) needsUnloadingHelp = unloading;
    _invalidateFare();
  }

  void selectVehicle(VehicleCategory v) {
    if (vehicle?.id != v.id) {
      vehicle = v;
      listing = null;
      fare = null;
    }
    notifyListeners();
  }

  void selectListing(TransporterListing l) {
    listing = l;
    notifyListeners();
  }

  void setFare(FareBreakdown f) {
    fare = f;
    notifyListeners();
  }

  void setPaymentMethod(PaymentMethod m) {
    paymentMethod = m;
    notifyListeners();
  }

  /// When cargo, route or date change, an earlier vehicle choice and price
  /// may no longer be valid, so we clear them.
  void _invalidateFromVehicle() {
    vehicle = null;
    listing = null;
    fare = null;
    notifyListeners();
  }

  void _invalidateFare() {
    fare = null;
    notifyListeners();
  }
}

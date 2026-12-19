import 'package:flutter_test/flutter_test.dart';
import 'package:transporter/core/utils/formatters.dart';
import 'package:transporter/data/mock/mock_places.dart';
import 'package:transporter/data/mock/mock_transporters.dart';
import 'package:transporter/data/mock/mock_vehicle_categories.dart';
import 'package:transporter/data/models/app_user.dart';
import 'package:transporter/data/models/cargo_item.dart';
import 'package:transporter/data/models/enums.dart';
import 'package:transporter/data/services/booking_service.dart';
import 'package:transporter/data/services/fare_service.dart';
import 'package:transporter/data/services/transporter_service.dart';

void main() {
  final pune1 = mockPlaces.firstWhere((p) => p.id == 'p-pun-3');
  final pune2 = mockPlaces.firstWhere((p) => p.id == 'p-pun-1');
  final miniClosed =
      mockVehicleCategories.firstWhere((v) => v.id == 'veh-mini-closed');
  // A Monday, so the "no Sundays" transporter is available.
  final monday = DateTime(2030, 1, 7);
  final sunday = DateTime(2030, 1, 6);

  final box = CargoItem(
    id: 'a', name: 'Box', category: 'x', goodsType: GoodsType.general,
    quantity: 1, length: 50, width: 50, height: 50,
    lengthUnit: LengthUnit.cm, weightPerItem: 10, weightUnit: WeightUnit.kg,
  );

  group('Formatters', () {
    test('Indian rupee grouping', () {
      expect(Formatters.rupees(125000), '₹1,25,000');
      expect(Formatters.rupees(999), '₹999');
      expect(Formatters.rupees(12345678), '₹1,23,45,678');
    });
  });

  group('Fare', () {
    test('total = subtotal + tax, and lines add up to subtotal', () async {
      final fare = await MockFareService().quote(FareRequest(
        vehicle: miniClosed, pickup: pune1, destination: pune2, stops: const [],
        items: [box], needsLoadingHelp: true, needsUnloadingHelp: false,
      ));
      final sum = fare.lines.fold<double>(0, (s, l) => s + l.amount);
      expect(sum, fare.subtotal);
      expect(fare.total, fare.subtotal + fare.tax);
      expect(fare.lines.any((l) => l.label.contains('Loading')), isTrue);
      expect(fare.transporterPayout, lessThan(fare.subtotal));
    });
  });

  group('Transporter matching rules', () {
    test('unverified, expired-document and offline vehicles are never shown', () async {
      final service = MockBookingService(MockTransporterService());
      for (final v in mockVehicleCategories) {
        final list = await service.findAvailableTransporters(
          vehicle: v, pickup: pune1, destination: pune2, pickupDate: monday,
        );
        for (final l in list) {
          expect(l.isVerified && l.documentsValid && l.isVehicleApproved && l.isOnline, isTrue);
          expect(l.id.startsWith('lst-x'), isFalse);
        }
      }
    });

    test('vehicle that does not work on Sundays is hidden on Sunday', () async {
      final service = MockBookingService(MockTransporterService());
      final sundayList = await service.findAvailableTransporters(
        vehicle: miniClosed, pickup: pune1, destination: pune2, pickupDate: sunday,
      );
      final mondayList = await service.findAvailableTransporters(
        vehicle: miniClosed, pickup: pune1, destination: pune2, pickupDate: monday,
      );
      expect(sundayList.any((l) => l.id == 'lst-11'), isFalse);
      expect(mondayList.any((l) => l.id == 'lst-11'), isTrue);
    });

    test('going offline hides the transporter', () async {
      final transporters = MockTransporterService();
      final service = MockBookingService(transporters);
      transporters.setOnline(demoTransporterProfileId, false);
      final list = await service.findAvailableTransporters(
        vehicle: miniClosed, pickup: pune1, destination: pune2, pickupDate: monday,
      );
      expect(list.any((l) => l.transporterProfileId == demoTransporterProfileId), isFalse);
    });
  });

  group('Booking life-cycle', () {
    test('book → accept → advance to delivered; vehicle busy that day', () async {
      final transporters = MockTransporterService();
      final service = MockBookingService(transporters);
      const customer = AppUser(
        id: 'c1', phone: '9876543210', name: 'Test', role: UserRole.customer,
        customerType: CustomerType.individual,
      );
      final listing = transporters.listingById('lst-01')!;
      final fare = await MockFareService().quote(FareRequest(
        vehicle: miniClosed, pickup: pune1, destination: pune2, stops: const [],
        items: [box], needsLoadingHelp: false, needsUnloadingHelp: false,
      ));
      NewBookingRequest request() => NewBookingRequest(
            customer: customer, items: [box], pickup: pune1, destination: pune2,
            stops: const [], pickupDate: monday, pickupHour: 10, pickupMinute: 0,
            needsLoadingHelp: false, needsUnloadingHelp: false,
            vehicle: miniClosed, listing: listing, fare: fare,
            paymentMethod: PaymentMethod.payOnDelivery,
          );

      final booking = await service.createBooking(request());
      expect(booking.status, BookingStatus.assigned);

      // The same vehicle cannot be double-booked on the same day.
      await expectLater(service.createBooking(request()), throwsA(isA<BookingException>()));

      await service.acceptBooking(booking.id);
      expect(booking.status, BookingStatus.confirmed);

      for (var i = 0; i < 5; i++) {
        await service.advanceTrip(booking.id);
      }
      expect(booking.status, BookingStatus.delivered);
      // Every stage was recorded.
      expect(booking.history.map((e) => e.status).toList(), BookingStatus.journey);

      // Cannot cancel after delivery.
      await expectLater(service.cancelBooking(booking.id, 'x'), throwsA(isA<BookingException>()));
    });
  });
}

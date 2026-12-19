import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:transporter/core/theme/app_theme.dart';
import 'package:transporter/data/mock/mock_places.dart';
import 'package:transporter/data/models/app_user.dart';
import 'package:transporter/data/models/cargo_item.dart';
import 'package:transporter/data/models/enums.dart';
import 'package:transporter/data/services/auth_service.dart';
import 'package:transporter/data/services/booking_service.dart';
import 'package:transporter/data/services/fare_service.dart';
import 'package:transporter/data/services/transporter_service.dart';
import 'package:transporter/features/customer/booking/cargo_details_screen.dart';
import 'package:transporter/state/app_scope.dart';
import 'package:transporter/state/booking_draft.dart';
import 'package:transporter/state/session_controller.dart';

void main() {
  testWidgets('customer completes a booking from cargo to confirmation',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final transporters = MockTransporterService();
    final bookings = MockBookingService(transporters);
    final session = SessionController()
      ..signIn(const AppUser(
        id: 'cust-1',
        phone: '9876543210',
        name: 'Priya Sharma',
        role: UserRole.customer,
        customerType: CustomerType.individual,
      ));

    // A draft as if the customer had filled the home screen and cargo form.
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final draft = BookingDraft()
      ..setPickup(mockPlaces.firstWhere((p) => p.id == 'p-pun-3'))
      ..setDestination(mockPlaces.firstWhere((p) => p.id == 'p-pun-1'))
      ..setSchedule(tomorrow, 11, 0)
      ..addItem(const CargoItem(
        id: 'i1',
        name: 'LED TVs',
        category: 'Electronics',
        goodsType: GoodsType.electronics,
        quantity: 6,
        length: 120,
        width: 20,
        height: 75,
        lengthUnit: LengthUnit.cm,
        weightPerItem: 18,
        weightUnit: WeightUnit.kg,
      ))
      ..setLoadingHelp(loading: true);

    await tester.pumpWidget(AppScope(
      session: session,
      auth: MockAuthService(),
      fares: MockFareService(),
      transporters: transporters,
      bookings: bookings,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<bool>(
                  settings: const RouteSettings(name: CargoDetailsScreen.routeName),
                  builder: (_) => CargoDetailsScreen(draft: draft),
                )),
                child: const Text('start'),
              ),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('start'));
    await tester.pumpAndSettle();

    // Step 1: cargo
    expect(find.text('6 × LED TVs'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 2: route & schedule
    expect(find.text('Route & schedule'), findsOneWidget);
    await tester.tap(find.text('Find the right vehicle'));
    await tester.pumpAndSettle();

    // Step 3: electronics → closed body, smallest is the mini closed truck.
    expect(find.text('Recommended vehicle'), findsOneWidget);
    expect(find.text('Mini Truck (Closed)'), findsOneWidget);
    await tester.tap(find.text('Find available transporters'));
    await tester.pumpAndSettle();

    // Step 4: only verified transporters, never the "KYC pending" one.
    expect(find.text('Shree Ganesh Logistics'), findsOneWidget);
    expect(find.textContaining('KYC pending'), findsNothing);
    await tester.tap(find.text('Select').first);
    await tester.pumpAndSettle();

    // Step 5: fare
    expect(find.text('Your fare'), findsOneWidget);
    expect(find.text('Loading assistance at pickup'), findsOneWidget);
    expect(find.textContaining('Special handling'), findsOneWidget);
    await tester.tap(find.text('Continue to review'));
    await tester.pumpAndSettle();

    // Step 6: confirm (must accept the terms first)
    // The checkbox is far down a lazy list: scroll until it is built,
    // then make sure it is fully on screen before tapping.
    await tester.scrollUntilVisible(find.byType(CheckboxListTile), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.textContaining('Confirm booking'));
    await tester.pumpAndSettle();

    expect(find.text('Booking placed!'), findsOneWidget);
    final created = bookings.bookingsForCustomer('cust-1');
    expect(created, hasLength(1));
    expect(created.single.status, BookingStatus.assigned);

    // Back to home closes the whole flow.
    await tester.tap(find.text('Back to home'));
    await tester.pumpAndSettle();
    expect(find.text('start'), findsOneWidget);
  });
}

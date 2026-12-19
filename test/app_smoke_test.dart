import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:transporter/app.dart';
import 'package:transporter/data/services/auth_service.dart';
import 'package:transporter/data/services/booking_service.dart';
import 'package:transporter/data/services/fare_service.dart';
import 'package:transporter/data/services/transporter_service.dart';
import 'package:transporter/state/app_scope.dart';
import 'package:transporter/state/session_controller.dart';

Widget buildApp() {
  final transporters = MockTransporterService();
  return AppScope(
    session: SessionController(),
    auth: MockAuthService(),
    fares: MockFareService(),
    transporters: transporters,
    bookings: MockBookingService(transporters),
    child: const TransporterApp(),
  );
}

/// Use a typical phone screen (360 × 780) instead of the default 800 × 600.
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {

  testWidgets('splash → onboarding → login → OTP → customer home',
      (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(buildApp());
    expect(find.text('Goods transport, booked in minutes'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Tell us what you are sending'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '9876543210');
    await tester.ensureVisible(find.text('Send OTP'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();
    expect(find.text('Verify your number'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();
    expect(find.textContaining('Hello, Priya'), findsOneWidget);
    expect(find.text('Book Transport'), findsOneWidget);
  });

  testWidgets('demo transporter sees dashboard with a sample request',
      (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(buildApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Demo transporter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demo transporter'));
    await tester.pump();
    await tester.ensureVisible(find.text('Send OTP'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();

    expect(find.text('You are online'), findsOneWidget);
    expect(find.text('Incoming requests (1)'), findsOneWidget);
  });
}

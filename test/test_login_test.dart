import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:transporter/core/config/app_config.dart';
import 'package:transporter/core/theme/app_theme.dart';
import 'package:transporter/data/models/app_user.dart';
import 'package:transporter/data/models/enums.dart';
import 'package:transporter/data/services/auth_service.dart';
import 'package:transporter/data/services/booking_service.dart';
import 'package:transporter/data/services/fare_service.dart';
import 'package:transporter/data/services/transporter_service.dart';
import 'package:transporter/features/auth/login_screen.dart';
import 'package:transporter/state/app_scope.dart';
import 'package:transporter/state/session_controller.dart';

/// Test login without a server. Fails the test if an OTP is requested.
class FakeTestLogin extends MockAuthService implements TestLoginService {
  FakeTestLogin({this.profile, this.error});
  final AppUser? profile;
  final String? error;
  int signIns = 0;
  AppUser? registered;

  @override
  Future<AppUser?> signInWithoutOtp() async {
    signIns++;
    if (error != null) throw BookingException(error!);
    return profile;
  }

  @override
  Future<void> sendOtp(String phone) async => fail('An OTP was requested');

  @override
  Future<AppUser> register(AppUser draft) async => registered = draft;
}

void main() {
  late SessionController session;

  Future<void> openLogin(WidgetTester tester, AuthService auth) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final transporters = MockTransporterService();
    session = SessionController();
    await tester.pumpWidget(AppScope(
      session: session,
      auth: auth,
      fares: MockFareService(),
      transporters: transporters,
      bookings: MockBookingService(transporters),
      isDemo: false,
      child: MaterialApp(theme: AppTheme.light(), home: const LoginScreen()),
    ));
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  const customer = AppUser(
    id: 'c1', phone: '9876543210', name: 'Asha', role: UserRole.customer,
    customerType: CustomerType.individual,
  );

  test('test login is off unless it is asked for', () {
    expect(AppConfig.useTestLogin, isFalse);
  });

  testWidgets('new transporter goes straight to registration, no OTP',
      (tester) async {
    final auth = FakeTestLogin();
    await openLogin(tester, auth);
    expect(find.textContaining('TEST MODE – OTP DISABLED'), findsOneWidget);
    expect(find.text('Send OTP'), findsNothing);

    await tapText(tester, 'Drive & earn');
    await tester.enterText(find.byType(TextFormField), '9000000001');
    await tapText(tester, 'Continue');

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.textContaining('not verified'), findsOneWidget);
    expect(find.text('City of operation'), findsOneWidget); // transporter form

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Full name (as on PAN)'), 'Ravi');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'City of operation'), 'Pune');
    await tester.scrollUntilVisible(find.text('Create account'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tapText(tester, 'Create account');

    expect(auth.registered?.phone, '9000000001');
    expect(auth.registered?.role, UserRole.transporter);
    expect(session.user?.role, UserRole.transporter);
  });

  testWidgets('an existing profile opens home without registering again',
      (tester) async {
    final auth = FakeTestLogin(profile: customer);
    await openLogin(tester, auth);
    await tester.enterText(find.byType(TextFormField), '9876543210');
    await tapText(tester, 'Continue');
    expect(session.user?.id, 'c1');
    expect(auth.registered, isNull);
    expect(find.textContaining('Hello, Asha'), findsOneWidget);
  });

  testWidgets('an invalid number does not create a user', (tester) async {
    final auth = FakeTestLogin();
    await openLogin(tester, auth);
    await tester.enterText(find.byType(TextFormField), '12345');
    await tapText(tester, 'Continue');
    expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);
    expect(auth.signIns, 0);
  });

  testWidgets('a server problem is shown and the user can try again',
      (tester) async {
    final auth = FakeTestLogin(error: 'Anonymous sign-ins are turned off');
    await openLogin(tester, auth);
    await tester.enterText(find.byType(TextFormField), '9876543210');
    await tapText(tester, 'Continue');
    expect(find.text('Anonymous sign-ins are turned off'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(session.user, isNull);
  });

  testWidgets('normal login still asks for an OTP', (tester) async {
    await openLogin(tester, MockAuthService());
    expect(find.textContaining('TEST MODE'), findsNothing);
    await tester.enterText(find.byType(TextFormField), '9876543210');
    await tapText(tester, 'Send OTP');
    expect(find.text('Verify your number'), findsOneWidget);
  });
}

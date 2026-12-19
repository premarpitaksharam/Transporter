import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'data/services/auth_service.dart';
import 'data/services/booking_service.dart';
import 'data/services/fare_service.dart';
import 'data/services/transporter_service.dart';
import 'data/supabase/supabase_auth_service.dart';
import 'data/supabase/supabase_booking_service.dart';
import 'data/supabase/supabase_catalog_service.dart';
import 'data/supabase/supabase_fare_service.dart';
import 'data/supabase/supabase_test_auth_service.dart';
import 'data/supabase/supabase_transporter_service.dart';
import 'state/app_scope.dart';
import 'state/session_controller.dart';

/// App starting point.
///
/// This is the ONLY place that decides whether the app uses the real
/// Supabase server or the demo (mock) services. See `AppConfig`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(AppConfig.useSupabase ? await _supabaseApp() : _demoApp());
}

Widget _demoApp() {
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

Future<Widget> _supabaseApp() async {
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabaseKey,
  );
  final client = Supabase.instance.client;
  final session = SessionController();
  final transporters = SupabaseTransporterService(client);
  final bookings = SupabaseBookingService(client);

  void runQuietly(Future<void> work) => unawaited(
        work.catchError((Object e) => debugPrint('Loading failed: $e')),
      );

  // Load the user's data after login and forget it after logout.
  session.addListener(() {
    final user = session.user;
    if (user == null) {
      transporters.stop();
      bookings.stop();
    } else {
      runQuietly(transporters.start(user));
      runQuietly(bookings.start(user));
    }
  });

  // Catch up when the user returns to the app. Lives as long as the app.
  AppLifecycleListener(onResume: () {
    runQuietly(transporters.refresh());
    runQuietly(bookings.refresh());
  });

  return AppScope(
    session: session,
    // Real OTP login, unless this is a test build (see AppConfig).
    auth: AppConfig.useTestLogin
        ? SupabaseTestAuthService(client)
        : SupabaseAuthService(client),
    fares: SupabaseFareService(client),
    transporters: transporters,
    bookings: bookings,
    catalog: SupabaseCatalogService(client),
    isDemo: false,
    child: const TransporterApp(),
  );
}

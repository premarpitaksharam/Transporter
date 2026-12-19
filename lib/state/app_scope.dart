import 'package:flutter/widgets.dart';

import '../data/services/auth_service.dart';
import '../data/services/booking_service.dart';
import '../data/services/catalog_service.dart';
import '../data/services/fare_service.dart';
import '../data/services/transporter_service.dart';
import 'session_controller.dart';

/// Makes the app's services available to every screen.
///
/// Any widget can write `AppScope.of(context).bookings` to reach them.
/// This is Flutter's built-in "InheritedWidget" mechanism, so we do not
/// need a state-management package for Phase 1.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.session,
    required this.auth,
    required this.fares,
    required this.transporters,
    required this.bookings,
    this.catalog = const MockCatalogService(),
    this.isDemo = true,
    required super.child,
  });

  final SessionController session;
  final AuthService auth;
  final FareService fares;
  final TransporterService transporters;
  final BookingService bookings;
  final CatalogService catalog;

  /// True when the app runs on sample data instead of the real server.
  /// Screens use it to show the "Demo mode" notices only when they are true.
  final bool isDemo;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found above this widget');
    return scope!;
  }

  // The service objects never change, so dependants never need rebuilding
  // because of AppScope itself (they listen to the services instead).
  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}

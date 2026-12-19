import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import 'json_mappers.dart';
import 'supabase_auth_service.dart';

/// ⚠️ TEMPORARY TEST LOGIN: no OTP, so the mobile number is NOT verified.
///
/// Each phone gets its own real Supabase user (with its own UUID) through
/// anonymous sign-in, so all database security rules still apply.
/// `main.dart` never uses this class in a release build, and the database
/// refuses these accounts unless test login is switched on there too.
///
/// To go back to real OTP login, set "TEST_LOGIN": false in
/// config/supabase.json. Nothing else in the app has to change.
class SupabaseTestAuthService extends SupabaseAuthService
    implements TestLoginService {
  SupabaseTestAuthService(super.client);

  @override
  Future<AppUser?> signInWithoutOtp() async {
    try {
      if (!await _canReuseSession()) await client.auth.signInAnonymously();
    } on AuthRetryableFetchException {
      throw const BookingException(
        'Could not reach the server. Check your internet connection.',
      );
    } on AuthException catch (e) {
      debugPrint('Test login failed ${e.code}: ${e.message}');
      throw BookingException(switch (e.code) {
        'anonymous_provider_disabled' =>
          'Anonymous sign-ins are turned off in the Supabase dashboard.',
        'over_request_rate_limit' =>
          'Too many test logins from this network. Please try again later.',
        _ => 'Test login failed: ${e.message}',
      });
    }
    return loadProfile();
  }

  /// True if this phone already has a test user, for example because the app
  /// was closed before registration was finished. Using it again avoids
  /// leaving unused users behind.
  Future<bool> _canReuseSession() async {
    if (!(client.auth.currentUser?.isAnonymous ?? false)) return false;
    try {
      await client.auth.getUser(); // asks the server if the user still exists
      return true;
    } on AuthRetryableFetchException {
      rethrow; // no internet: do not throw the account away
    } on AuthException {
      return false; // for example, the test users were deleted
    }
  }

  /// Unlike real login, a saved test session is accepted here.
  @override
  Future<AppUser?> restoreSession() async =>
      client.auth.currentSession == null ? null : loadProfile();

  /// Also sends the typed number. The server saves it as NOT verified.
  @override
  Json registrationData(AppUser draft) => {
        ...super.registrationData(draft),
        'test_phone': draft.phone,
      };
}

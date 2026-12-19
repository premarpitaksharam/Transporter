import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import 'json_mappers.dart';
import 'server_call.dart';

/// Real mobile-number login. Supabase sends and checks the OTP, and keeps
/// the session on the phone so the user stays logged in.
class SupabaseAuthService implements AuthService {
  SupabaseAuthService(this.client);

  @protected
  final SupabaseClient client;

  static String _international(String phone) => '+91$phone';

  @override
  Future<void> sendOtp(String phone) async {
    try {
      await client.auth.signInWithOtp(phone: _international(phone));
    } on AuthException catch (e) {
      debugPrint('OTP error ${e.code}: ${e.message}');
      throw BookingException(
        e.statusCode == '429'
            ? 'Too many attempts. Please wait a minute and try again.'
            : 'Please check the number and your internet connection.',
      );
    }
  }

  @override
  Future<OtpResult> verifyOtp(String phone, String otp) async {
    try {
      await client.auth.verifyOTP(
        phone: _international(phone),
        token: otp,
        type: OtpType.sms,
      );
      return OtpResult.success(await loadProfile());
    } on AuthRetryableFetchException {
      return const OtpResult.failure(
        'Could not reach the server. Check your internet connection.',
      );
    } on AuthException catch (e) {
      debugPrint('OTP check failed ${e.code}: ${e.message}');
      return const OtpResult.failure('Incorrect or expired OTP. Please try again.');
    } on BookingException catch (e) {
      return OtpResult.failure(e.message);
    }
  }

  @override
  Future<AppUser?> restoreSession() async {
    final user = client.auth.currentUser;
    if (user == null) return null;
    if (user.isAnonymous) {
      // Left over from a test build. It was never verified, so log it out.
      await signOut();
      return null;
    }
    return loadProfile();
  }

  /// Null means: the number is verified but not registered yet.
  @protected
  Future<AppUser?> loadProfile() => serverCall(() async {
        final json = await client.rpc<dynamic>('my_profile');
        return json == null ? null : userFromJson(json as Json);
      });

  @override
  Future<AppUser> register(AppUser draft) => serverCall(() async {
        final json = await client.rpc<dynamic>(
          'register_profile',
          params: {'p': registrationData(draft)},
        );
        return userFromJson(json as Json);
      });

  /// What is sent to the server when a new user registers.
  @protected
  Json registrationData(AppUser draft) => registrationToJson(draft);

  @override
  Future<void> signOut() async {
    try {
      // "local" logs out this phone only, not the user's other devices.
      await client.auth.signOut(scope: SignOutScope.local);
    } on AuthException catch (e) {
      debugPrint('Sign-out: ${e.message}');
    }
  }

  @override
  Future<void> requestAccountRecovery({
    required String registeredEmailOrGstin,
    required String newPhone,
  }) =>
      serverCall(() => client.rpc<dynamic>('request_account_recovery', params: {
            'p_identifier': registeredEmailOrGstin,
            'p_new_phone': newPhone,
          }));
}

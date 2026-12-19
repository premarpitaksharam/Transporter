import 'package:flutter/foundation.dart';

/// Connection settings, supplied when the app is built or run:
///
///   flutter run --dart-define-from-file=config/supabase.json
///
/// Without that file the app starts in demo mode with sample data.
class AppConfig {
  AppConfig._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// The PUBLISHABLE key. It is safe inside an app because the database
  /// rules decide what each user may do. Never put a secret key here.
  static const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static const useSupabase = supabaseUrl != '' && supabaseKey != '';

  /// ⚠️ TEMPORARY: log in without an OTP while testing.
  ///
  /// Turned on by "TEST_LOGIN": true in config/supabase.json. Release builds
  /// ALWAYS use real OTP login, whatever the file says (`!kReleaseMode`).
  static const useTestLogin =
      !kReleaseMode && useSupabase && bool.fromEnvironment('TEST_LOGIN');
}

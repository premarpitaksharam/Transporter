import '../../core/utils/id_generator.dart';
import '../mock/mock_transporters.dart';
import '../models/app_user.dart';
import '../models/enums.dart';

/// Result of checking an OTP.
class OtpResult {
  const OtpResult.success(this.existingUser)
      : isValid = true,
        error = null;
  const OtpResult.failure(this.error)
      : isValid = false,
        existingUser = null;

  final bool isValid;

  /// Null when the number is valid but not registered yet → show sign-up.
  final AppUser? existingUser;
  final String? error;
}

/// What the screens need from authentication.
///
/// The screens only know about this interface. `SupabaseAuthService` is the
/// real version; `main.dart` chooses which one is used.
abstract class AuthService {
  Future<void> sendOtp(String phone);
  Future<OtpResult> verifyOtp(String phone, String otp);
  Future<AppUser> register(AppUser draft);

  /// The user still logged in from last time, or null.
  Future<AppUser?> restoreSession();
  Future<void> signOut();

  /// Account recovery for a user who lost access to their old number.
  Future<void> requestAccountRecovery({
    required String registeredEmailOrGstin,
    required String newPhone,
  });
}

/// ⚠️ TEMPORARY. Extra ability of the service used for testing without SMS.
/// If the app's `AuthService` is also a `TestLoginService`, the login screen
/// skips the OTP and shows "TEST MODE".
abstract interface class TestLoginService {
  /// Signs this phone in without checking the number. Returns the user's
  /// profile, or null if they still have to register.
  Future<AppUser?> signInWithoutOtp();
}

/// ⚠️ MOCK — NO SMS IS SENT.
///
/// The OTP is always [demoOtp]. Users exist only in memory and disappear
/// when the app restarts. Do not ship this to real users.
class MockAuthService implements AuthService {
  static const String demoOtp = '123456';
  static const String demoCustomerPhone = '9876543210';
  static const String demoTransporterPhone = '9123456780';

  final Map<String, AppUser> _usersByPhone = {
    demoCustomerPhone: AppUser(
      id: IdGenerator.uuid(),
      phone: demoCustomerPhone,
      name: 'Priya Sharma',
      email: 'priya@example.com',
      role: UserRole.customer,
      customerType: CustomerType.individual,
    ),
    demoTransporterPhone: AppUser(
      id: IdGenerator.uuid(),
      phone: demoTransporterPhone,
      name: 'Mahesh Kulkarni',
      role: UserRole.transporter,
      transporterType: TransporterType.fleet,
      companyName: 'Shree Ganesh Logistics',
      city: 'Pune',
      transporterProfileId: demoTransporterProfileId,
    ),
  };

  @override
  Future<void> sendOtp(String phone) async {
    // Simulate network delay so loading indicators can be seen.
    await Future<void>.delayed(const Duration(milliseconds: 700));
  }

  @override
  Future<OtpResult> verifyOtp(String phone, String otp) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (otp != demoOtp) {
      return const OtpResult.failure('Incorrect OTP. Please try again.');
    }
    return OtpResult.success(_usersByPhone[phone]);
  }

  @override
  Future<AppUser> register(AppUser draft) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    _usersByPhone[draft.phone] = draft;
    return draft;
  }

  @override
  Future<AppUser?> restoreSession() async => null;

  @override
  Future<void> signOut() async {}

  @override
  Future<void> requestAccountRecovery({
    required String registeredEmailOrGstin,
    required String newPhone,
  }) async {
    // A real system creates a support ticket and verifies identity manually.
    await Future<void>.delayed(const Duration(milliseconds: 800));
  }
}

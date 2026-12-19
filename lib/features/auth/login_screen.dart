import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../data/models/enums.dart';
import '../../data/services/auth_service.dart';
import '../../state/app_scope.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/common_widgets.dart';
import 'otp_screen.dart';
import 'recover_account_screen.dart';
import 'register_screen.dart';

/// Screen 1c: Enter mobile number. The same screen serves customers and
/// transporters; the toggle at the top chooses which.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  UserRole _role = UserRole.customer;
  bool _sending = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    final phone = _phoneController.text.trim();
    try {
      await AppScope.of(context).auth.sendOtp(phone);
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OtpScreen(phone: phone, role: _role),
        ),
      );
    } catch (e) {
      if (mounted) showMessage(context, 'Could not send OTP: $e', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// ⚠️ TEMPORARY test login: goes straight on without an OTP.
  Future<void> _continueWithoutOtp(TestLoginService testLogin) async {
    if (_sending || !_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    final phone = _phoneController.text.trim();
    final scope = AppScope.of(context);
    try {
      final user = await testLogin.signInWithoutOtp();
      if (!mounted) return;
      if (user == null) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => RegisterScreen(phone: phone, role: _role),
          ),
        );
      } else if (user.role != _role) {
        showMessage(
          context,
          'This phone is registered as a ${user.role.label.toLowerCase()}. '
          'Please choose that option.',
          error: true,
        );
      } else {
        scope.session.signIn(user);
        openHomeFor(context, user);
      }
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _fillDemo(String phone, UserRole role) {
    setState(() {
      _role = role;
      _phoneController.text = phone;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final auth = AppScope.of(context).auth;
    final testLogin = auth is TestLoginService ? auth as TestLoginService : null;
    final onContinue = testLogin == null
        ? _sendOtp
        : () => _continueWithoutOtp(testLogin);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: AppLogo(size: 44, showName: true),
              ),
              SizedBox(height: testLogin == null ? 40 : 24),
              if (testLogin != null) ...const [
                MockNotice(
                  'Your number is saved but not verified, and no SMS is sent. '
                  'If you log out, you cannot get back into this test account.',
                  title: 'TEST MODE – OTP DISABLED',
                ),
                SizedBox(height: 24),
              ],
              Text('Welcome', style: t.headlineMedium),
              const SizedBox(height: 6),
              const Text(
                'Log in or create an account with your mobile number.',
                style: TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 28),
              Text('I want to', style: t.titleMedium),
              const SizedBox(height: 10),
              SegmentedButton<UserRole>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  selectedBackgroundColor: AppColors.navy,
                  selectedForegroundColor: Colors.white,
                ),
                segments: const [
                  ButtonSegment(
                    value: UserRole.customer,
                    icon: Icon(Icons.inventory_2_outlined),
                    label: Text('Book transport'),
                  ),
                  ButtonSegment(
                    value: UserRole.transporter,
                    icon: Icon(Icons.local_shipping_outlined),
                    label: Text('Drive & earn'),
                  ),
                ],
                selected: {_role},
                onSelectionChanged: (s) => setState(() => _role = s.first),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: Validators.indianMobile,
                style: const TextStyle(fontSize: 18, letterSpacing: 1.2),
                decoration: const InputDecoration(
                  labelText: 'Mobile number',
                  counterText: '',
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(left: 16, right: 8),
                    child: Text(
                      '+91',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  prefixIconConstraints: BoxConstraints(minWidth: 0, minHeight: 0),
                ),
                onFieldSubmitted: (_) => onContinue(),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: testLogin == null ? 'Send OTP' : 'Continue',
                isLoading: _sending,
                onPressed: onContinue,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RecoverAccountScreen(),
                  ),
                ),
                child: const Text('Lost access to your number? Recover account'),
              ),
              if (AppScope.of(context).isDemo) ...[
              const SizedBox(height: 16),
              const MockNotice(
                'No SMS is sent. Use OTP ${MockAuthService.demoOtp}. '
                'Any new number takes you to registration.',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.person_outline, size: 18),
                    label: const Text('Demo customer'),
                    onPressed: () => _fillDemo(
                      MockAuthService.demoCustomerPhone,
                      UserRole.customer,
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.local_shipping_outlined, size: 18),
                    label: const Text('Demo transporter'),
                    onPressed: () => _fillDemo(
                      MockAuthService.demoTransporterPhone,
                      UserRole.transporter,
                    ),
                  ),
                ],
              ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

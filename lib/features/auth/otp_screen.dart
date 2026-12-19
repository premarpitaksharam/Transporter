import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/enums.dart';
import '../../state/app_scope.dart';
import '../../widgets/common_widgets.dart';
import 'register_screen.dart';

/// Screen 1d: Enter the 6-digit OTP.
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.phone, required this.role});

  final String phone;
  final UserRole role;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _otpController = TextEditingController();
  bool _verifying = false;
  String? _error;

  // Resend countdown
  static const _resendSeconds = 30;
  int _secondsLeft = _resendSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = _resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) t.cancel();
      setState(() => _secondsLeft--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    try {
      await AppScope.of(context).auth.sendOtp(widget.phone);
    } catch (e) {
      if (mounted) showMessage(context, 'Could not send OTP: $e', error: true);
      return;
    }
    if (!mounted) return;
    showMessage(context, 'OTP sent again');
    _startTimer();
  }

  Future<void> _verify() async {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      setState(() => _error = 'Enter the 6-digit OTP');
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
    });
    final scope = AppScope.of(context);
    final result = await scope.auth.verifyOtp(widget.phone, otp);
    if (!mounted) return;
    setState(() => _verifying = false);

    if (!result.isValid) {
      setState(() => _error = result.error);
      return;
    }

    final user = result.existingUser;
    if (user == null) {
      // New number → registration.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => RegisterScreen(phone: widget.phone, role: widget.role),
        ),
      );
      return;
    }

    if (user.role != widget.role) {
      setState(() => _error =
          'This number is registered as a ${user.role.label.toLowerCase()}. '
          'Go back and choose the correct option.');
      await scope.auth.signOut();
      return;
    }

    scope.session.signIn(user);
    openHomeFor(context, user);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(backgroundColor: AppColors.surface),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            Text('Verify your number',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                text: 'Enter the 6-digit code sent to ',
                children: [
                  TextSpan(
                    text: Formatters.phone(widget.phone),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 28),
            TextField(
              controller: _otpController,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(
                fontSize: 28,
                letterSpacing: 14,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                counterText: '',
                hintText: '••••••',
                errorText: _error,
                errorMaxLines: 3,
              ),
              onChanged: (v) {
                if (v.length == 6) _verify();
              },
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Verify & continue',
              isLoading: _verifying,
              onPressed: _verify,
            ),
            const SizedBox(height: 12),
            Center(
              child: _secondsLeft > 0
                  ? Text('Resend OTP in $_secondsLeft s')
                  : TextButton(
                      onPressed: _resend,
                      child: const Text('Resend OTP'),
                    ),
            ),
            if (AppScope.of(context).isDemo) ...const [
              SizedBox(height: 16),
              MockNotice('No SMS was sent. Enter 123456.'),
            ],
          ],
        ),
      ),
    );
  }
}

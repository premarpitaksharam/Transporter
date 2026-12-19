import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../state/app_scope.dart';
import '../../widgets/common_widgets.dart';

/// Screen 1f: Recover an account when the user no longer has the
/// registered mobile number (OTP login already covers "forgot password",
/// because there is no password).
class RecoverAccountScreen extends StatefulWidget {
  const RecoverAccountScreen({super.key});

  @override
  State<RecoverAccountScreen> createState() => _RecoverAccountScreenState();
}

class _RecoverAccountScreenState extends State<RecoverAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _newPhone = TextEditingController();
  bool _sending = false;
  bool _submitted = false;

  @override
  void dispose() {
    _identifier.dispose();
    _newPhone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      await AppScope.of(context).auth.requestAccountRecovery(
            registeredEmailOrGstin: _identifier.text.trim(),
            newPhone: _newPhone.text.trim(),
          );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showMessage(context, '$e', error: true);
      return;
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      _submitted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recover account')),
      body: _submitted ? _successView() : _form(),
    );
  }

  Widget _form() => Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Changed or lost your mobile number? Tell us how to find your '
              'account and the new number you want to use. For your safety, '
              'our support team verifies your identity before moving the account.',
              style: TextStyle(fontSize: 15, height: 1.4),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _identifier,
              decoration: const InputDecoration(
                labelText: 'Registered email or GSTIN',
              ),
              validator: (v) =>
                  Validators.required(v, field: 'Email or GSTIN'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _newPhone,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'New mobile number',
                prefixText: '+91 ',
                counterText: '',
              ),
              validator: Validators.indianMobile,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Submit recovery request',
              isLoading: _sending,
              onPressed: _submit,
            ),
            if (AppScope.of(context).isDemo) ...const [
              SizedBox(height: 16),
              MockNotice('In demo mode the request is not sent anywhere.'),
            ],
          ],
        ),
      );

  Widget _successView() => EmptyState(
        icon: Icons.mark_email_read_outlined,
        title: 'Request received',
        message: 'Our support team will contact you to verify your identity, '
            'usually within 1 working day.'
            '${AppScope.of(context).isDemo ? '\n\n(Demo: no request was actually sent.)' : ''}',
        action: OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.navy,
            minimumSize: const Size(200, 52),
          ),
          child: const Text('Back to login'),
        ),
      );
}

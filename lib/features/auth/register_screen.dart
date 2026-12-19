import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/id_generator.dart';
import '../../core/utils/validators.dart';
import '../../data/models/app_user.dart';
import '../../data/models/enums.dart';
import '../../data/services/auth_service.dart';
import '../../state/app_scope.dart';
import '../../widgets/common_widgets.dart';
import 'legal_documents.dart';

/// Screen 1e: Registration for new users.
/// Customers choose Individual or Business; transporters choose Individual
/// owner or Fleet company.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.phone, required this.role});

  final String phone;
  final UserRole role;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _businessName = TextEditingController();
  final _gstin = TextEditingController();
  final _companyName = TextEditingController();
  final _city = TextEditingController();
  final _pan = TextEditingController();

  CustomerType _customerType = CustomerType.individual;
  TransporterType _transporterType = TransporterType.individual;
  bool _acceptedTerms = false;
  bool _saving = false;

  bool get _isCustomer => widget.role == UserRole.customer;

  @override
  void dispose() {
    for (final c in [_name, _email, _businessName, _gstin, _companyName, _city, _pan]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptedTerms) {
      showMessage(context, 'Please accept the terms to continue', error: true);
      return;
    }
    setState(() => _saving = true);

    String? clean(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();

    final draft = AppUser(
      id: IdGenerator.uuid(),
      phone: widget.phone,
      name: _name.text.trim(),
      role: widget.role,
      email: clean(_email),
      customerType: _isCustomer ? _customerType : null,
      businessName: _isCustomer && _customerType == CustomerType.business
          ? clean(_businessName)
          : null,
      gstin: _isCustomer ? clean(_gstin)?.toUpperCase() : null,
      transporterType: _isCustomer ? null : _transporterType,
      companyName: !_isCustomer && _transporterType == TransporterType.fleet
          ? clean(_companyName)
          : null,
      city: _isCustomer ? null : clean(_city),
      pan: _isCustomer ? null : clean(_pan)?.toUpperCase(),
      // New transporters have no approved vehicles yet.
      transporterProfileId: _isCustomer ? null : IdGenerator.uuid(),
    );

    final scope = AppScope.of(context);
    try {
      final user = await scope.auth.register(draft);
      if (!mounted) return;
      scope.session.signIn(user);
      openHomeFor(context, user);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    // True only in test builds, where nobody checked the number.
    final isUnverified = AppScope.of(context).auth is TestLoginService;
    return Scaffold(
      appBar: AppBar(title: const Text('Create your account')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    isUnverified ? Icons.science_outlined : Icons.verified,
                    color: isUnverified ? AppColors.warning : AppColors.success,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${Formatters.phone(widget.phone)} '
                      '${isUnverified ? "– test number, not verified" : "verified"}',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (_isCustomer) ..._customerFields() else ..._transporterFields(),
            const SizedBox(height: 12),
            CheckboxListTile(
              value: _acceptedTerms,
              onChanged: (v) => setState(() => _acceptedTerms = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: Text.rich(
                TextSpan(
                  text: 'I agree to the ',
                  children: [
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: GestureDetector(
                        onTap: () => showLegalDocument(
                          context,
                          _isCustomer
                              ? LegalDocument.customerTerms
                              : LegalDocument.transporterAgreement,
                        ),
                        child: Text(
                          _isCustomer
                              ? 'Customer Terms'
                              : 'Transporter Agreement',
                          style: const TextStyle(
                            color: AppColors.info,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                    const TextSpan(text: ' and '),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: GestureDetector(
                        onTap: () => showLegalDocument(
                          context,
                          LegalDocument.privacyPolicy,
                        ),
                        child: const Text(
                          'Privacy Policy',
                          style: TextStyle(
                            color: AppColors.info,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Create account',
              isLoading: _saving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _customerFields() => [
        Text('Account type', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        SegmentedButton<CustomerType>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          segments: const [
            ButtonSegment(
              value: CustomerType.individual,
              icon: Icon(Icons.person_outline),
              label: Text('Individual'),
            ),
            ButtonSegment(
              value: CustomerType.business,
              icon: Icon(Icons.business_outlined),
              label: Text('Business'),
            ),
          ],
          selected: {_customerType},
          onSelectionChanged: (s) => setState(() => _customerType = s.first),
        ),
        const SizedBox(height: 20),
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: _customerType == CustomerType.business
                ? 'Your name (contact person)'
                : 'Full name',
          ),
          validator: (v) => Validators.required(v, field: 'Name'),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email (optional – used for invoices & recovery)',
          ),
          validator: (v) => Validators.email(v, optional: true),
        ),
        if (_customerType == CustomerType.business) ...[
          const SizedBox(height: 14),
          TextFormField(
            controller: _businessName,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Business / organisation name',
            ),
            validator: (v) => Validators.required(v, field: 'Business name'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _gstin,
            textCapitalization: TextCapitalization.characters,
            maxLength: 15,
            decoration: const InputDecoration(
              labelText: 'GSTIN (optional – for GST invoices)',
              counterText: '',
            ),
            validator: (v) => Validators.gstin(v),
          ),
          const SizedBox(height: 12),
          const MockNotice(
            'Adding employees and multiple business locations comes in a later phase.',
            title: 'Coming later',
          ),
        ],
      ];

  List<Widget> _transporterFields() => [
        Text('You are', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        SegmentedButton<TransporterType>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          segments: const [
            ButtonSegment(
              value: TransporterType.individual,
              icon: Icon(Icons.person_outline),
              label: Text('Vehicle owner'),
            ),
            ButtonSegment(
              value: TransporterType.fleet,
              icon: Icon(Icons.apartment_outlined),
              label: Text('Fleet company'),
            ),
          ],
          selected: {_transporterType},
          onSelectionChanged: (s) => setState(() => _transporterType = s.first),
        ),
        const SizedBox(height: 20),
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Full name (as on PAN)'),
          validator: (v) => Validators.required(v, field: 'Name'),
        ),
        if (_transporterType == TransporterType.fleet) ...[
          const SizedBox(height: 14),
          TextFormField(
            controller: _companyName,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Company name'),
            validator: (v) => Validators.required(v, field: 'Company name'),
          ),
        ],
        const SizedBox(height: 14),
        TextFormField(
          controller: _city,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'City of operation'),
          validator: (v) => Validators.required(v, field: 'City'),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _pan,
          textCapitalization: TextCapitalization.characters,
          maxLength: 10,
          decoration: const InputDecoration(
            labelText: 'PAN (optional now, required for verification)',
            counterText: '',
          ),
          validator: (v) => Validators.pan(v),
        ),
        const SizedBox(height: 12),
        const MockNotice(
          'Address, bank account, KYC documents, vehicles and drivers are '
          'collected in a later update. Until an administrator verifies them, your '
          'account cannot receive bookings.',
          title: 'Next step',
        ),
      ];
}

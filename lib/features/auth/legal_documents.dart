import 'package:material_ui/material_ui.dart';

import '../../widgets/common_widgets.dart';

enum LegalDocument {
  customerTerms('Customer Terms of Service'),
  transporterAgreement('Transporter Agreement'),
  privacyPolicy('Privacy Policy'),
  bookingTerms('Booking & Cancellation Terms');

  const LegalDocument(this.title);
  final String title;
}

/// Shows a legal document.
///
/// ⚠️ PLACEHOLDER: the real documents must be drafted by a qualified lawyer
/// (covering e.g. the Carriage by Road Act 2007, Motor Vehicles Act 1988,
/// GST, the Consumer Protection Act 2019 / e-commerce rules, and the
/// Digital Personal Data Protection Act 2023). A "facilitator" disclaimer
/// does not remove statutory responsibilities. The text below only lists
/// the topics each document is expected to cover.
void showLegalDocument(BuildContext context, LegalDocument doc) {
  const topics = {
    LegalDocument.customerTerms: [
      'Role of the platform as a technology facilitator and its limits',
      'Customer duties: accurate description, weight and nature of goods',
      'Prohibited and restricted goods (hazardous, illegal, etc.)',
      'Fixed pricing, taxes, tolls and payment terms',
      'Liability for loss or damage, claims process and limits',
      'Cancellation, refunds and dispute resolution',
    ],
    LegalDocument.transporterAgreement: [
      'Obligation to hold valid RC, permit, fitness, insurance, PUC and licence',
      'Compliance with weight limits and all road transport laws',
      'Acceptance of platform-calculated fares without negotiation',
      'Goods consignment note / e-way bill responsibilities',
      'Payout schedule, commission and tax deductions',
      'Suspension rules for non-compliance',
    ],
    LegalDocument.privacyPolicy: [
      'What personal data is collected (phone, location, documents)',
      'Why it is collected and how long it is kept',
      'Location sharing during trips only',
      'User rights under the DPDP Act 2023 and how to exercise them',
    ],
    LegalDocument.bookingTerms: [
      'Free cancellation window and cancellation charges',
      'Refund timelines',
      'Waiting-time and extra-stop charges',
      'Customer responsibility for documents such as invoices / e-way bills',
    ],
  };

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(doc.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            const MockNotice(
              'This is a placeholder. The final text must be prepared by a '
              'lawyer before launch.',
              title: 'Draft',
            ),
            const SizedBox(height: 12),
            const Text('This document will cover:'),
            const SizedBox(height: 8),
            for (final t in topics[doc]!)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•  '),
                    Expanded(child: Text(t)),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

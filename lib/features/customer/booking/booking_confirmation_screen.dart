import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/enums.dart';
import '../../../data/services/booking_service.dart';
import '../../../state/app_scope.dart';
import '../../../state/booking_draft.dart';
import '../../../widgets/booking_widgets.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/fare_breakdown_card.dart';
import '../../../widgets/vehicle_illustration.dart';
import '../../auth/legal_documents.dart';
import 'booking_success_screen.dart';
import 'cargo_details_screen.dart';

/// Screen 8: Review everything and confirm.
class BookingConfirmationScreen extends StatefulWidget {
  const BookingConfirmationScreen({super.key, required this.draft});
  final BookingDraft draft;

  @override
  State<BookingConfirmationScreen> createState() =>
      _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  bool _acceptedTerms = false;
  bool _submitting = false;

  BookingDraft get d => widget.draft;

  Future<void> _confirm() async {
    if (!_acceptedTerms) {
      showMessage(context, 'Please accept the booking terms', error: true);
      return;
    }
    setState(() => _submitting = true);
    final scope = AppScope.of(context);
    try {
      final booking = await scope.bookings.createBooking(NewBookingRequest(
        customer: scope.session.user!,
        items: List.of(d.items),
        pickup: d.pickup!,
        destination: d.destination!,
        stops: List.of(d.stops),
        pickupDate: d.pickupDate!,
        pickupHour: d.pickupHour!,
        pickupMinute: d.pickupMinute!,
        needsLoadingHelp: d.needsLoadingHelp,
        needsUnloadingHelp: d.needsUnloadingHelp,
        vehicle: d.vehicle!,
        listing: d.listing!,
        fare: d.fare!,
        paymentMethod: d.paymentMethod,
      ));
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BookingSuccessScreen(booking: booking),
        ),
      );
    } on BookingException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final listing = d.listing!;
    final vehicle = d.vehicle!;
    return Scaffold(
      appBar: AppBar(title: const Text('Book transport')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          const StepHeader(
            step: 6,
            total: bookingSteps,
            title: 'Review & confirm',
            subtitle: 'Please check everything before you confirm.',
          ),
          const SizedBox(height: 20),

          const SectionTitle('Goods'),
          AppCard(
            child: Column(
              children: [
                for (final item in d.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.inventory_2_outlined,
                            size: 18, color: AppColors.textSecondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${item.quantity} × ${item.name} (${item.goodsType.label})',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary)),
                              Text('${item.dimensionsText} · ${item.weightText}',
                                  style: const TextStyle(fontSize: 12.5)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                if (d.needsLoadingHelp || d.needsUnloadingHelp) ...[
                  const Divider(height: 20),
                  InfoRow('Loading help', d.needsLoadingHelp ? 'Yes' : 'No'),
                  InfoRow('Unloading help', d.needsUnloadingHelp ? 'Yes' : 'No'),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          const SectionTitle('Route & schedule'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RouteSummary(
                  pickup: d.pickup!,
                  destination: d.destination!,
                  stops: d.stops,
                  showDetails: true,
                ),
                const Divider(height: 24),
                InfoRow('Pickup',
                    '${Formatters.date(d.pickupDate!)}, ${Formatters.time(d.pickupHour!, d.pickupMinute!)}'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const SectionTitle('Vehicle & transporter'),
          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    VehicleIllustration(vehicle: vehicle, height: 50),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(vehicle.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary)),
                          Text('Max ${Formatters.weightKg(vehicle.payloadKg)} · '
                              '${vehicle.bodyType.label}',
                              style: const TextStyle(fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                InfoRow('Transporter', listing.transporterName),
                InfoRow(
                    'Rating',
                    listing.rating == 0
                        ? 'No ratings yet'
                        : '${listing.rating.toStringAsFixed(1)} ★'),
                InfoRow('Vehicle no.', listing.maskedRegistration),
                const InfoRow('Verification', 'KYC, RC & documents verified'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const SectionTitle('Fare'),
          FareBreakdownCard(fare: d.fare!),
          const SizedBox(height: 16),

          const SectionTitle('Payment method'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    d.paymentMethod == PaymentMethod.payOnDelivery
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: AppColors.orange,
                  ),
                  title: Text(PaymentMethod.payOnDelivery.label),
                  onTap: () => setState(
                      () => d.setPaymentMethod(PaymentMethod.payOnDelivery)),
                ),
                const Divider(height: 1),
                ListTile(
                  enabled: false,
                  leading: const Icon(Icons.radio_button_off),
                  title: Text(PaymentMethod.online.label),
                  trailing: const Pill('Phase 3', color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          CheckboxListTile(
            value: _acceptedTerms,
            onChanged: (v) => setState(() => _acceptedTerms = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'I confirm the goods details are correct and contain no '
              'prohibited or hazardous items, and I accept the booking & '
              'cancellation terms.',
              style: TextStyle(fontSize: 13.5),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () =>
                  showLegalDocument(context, LegalDocument.bookingTerms),
              child: const Text('Read booking & cancellation terms'),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(
          label: 'Confirm booking · ${Formatters.rupees(d.fare!.total)}',
          isLoading: _submitting,
          color: AppColors.orange,
          onPressed: _confirm,
        ),
      ),
    );
  }
}

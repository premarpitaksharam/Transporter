import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../state/app_scope.dart';
import '../../../state/booking_draft.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/fare_breakdown_card.dart';
import 'booking_confirmation_screen.dart';
import 'cargo_details_screen.dart';

/// Screen 7: Full fare breakdown.
///
/// This screen only DISPLAYS the price it received from the FareService.
/// It does no maths itself, so the price cannot be changed by the app.
class FareScreen extends StatelessWidget {
  const FareScreen({super.key, required this.draft});
  final BookingDraft draft;

  @override
  Widget build(BuildContext context) {
    final fare = draft.fare!;
    return Scaffold(
      appBar: AppBar(title: const Text('Book transport')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          StepHeader(
            step: 5,
            total: bookingSteps,
            title: 'Your fare',
            subtitle: '${draft.vehicle!.name} with ${draft.listing!.transporterName}',
          ),
          const SizedBox(height: 20),
          FareBreakdownCard(fare: fare),
          const SizedBox(height: 16),
          const _Promise(
            icon: Icons.lock_outline,
            title: 'Fixed price, no bargaining',
            text: 'The fare is set by the platform. The transporter cannot '
                'change it or ask for more.',
          ),
          const _Promise(
            icon: Icons.calculate_outlined,
            title: 'How it is calculated',
            text: 'Base fare + distance charge + any services you chose '
                '(loading help, special handling, stops) + estimated tolls + GST.',
          ),
          const SizedBox(height: 8),
          if (AppScope.of(context).isDemo)
            const MockNotice(
              'This price uses SAMPLE rates calculated on the phone.',
            )
          else
            const MockNotice(
              'Calculated and stored on the server. The rates are still sample '
              'values until the administrator sets the real ones.',
              title: 'Sample rates',
            ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(
          label: 'Continue to review',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => BookingConfirmationScreen(draft: draft),
            ),
          ),
        ),
      ),
    );
  }
}

class _Promise extends StatelessWidget {
  const _Promise({required this.icon, required this.title, required this.text});
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.successLight,
            child: Icon(icon, size: 18, color: AppColors.success),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                Text(text, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

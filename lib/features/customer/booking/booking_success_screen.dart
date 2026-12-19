import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/booking.dart';
import '../../../widgets/common_widgets.dart';
import '../tracking/tracking_screen.dart';
import 'cargo_details_screen.dart';

/// Shown after the booking is created.
class BookingSuccessScreen extends StatelessWidget {
  const BookingSuccessScreen({super.key, required this.booking});
  final Booking booking;

  void _track(BuildContext context) {
    final navigator = Navigator.of(context);
    finishBookingFlow(context);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => TrackingScreen(bookingId: booking.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The back button goes home rather than back into the finished flow.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) finishBookingFlow(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.elasticOut,
                  builder: (_, v, child) => Transform.scale(scale: v, child: child),
                  child: const CircleAvatar(
                    radius: 48,
                    backgroundColor: AppColors.success,
                    child: Icon(Icons.check_rounded, size: 60, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 28),
                Text('Booking placed!',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  'Booking ${booking.bookingNumber}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: AppColors.textPrimary),
                ),
                const SizedBox(height: 12),
                Text(
                  '${booking.listing.transporterName} has been assigned and '
                  'must accept your request. We will keep you updated.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15, height: 1.4),
                ),
                const SizedBox(height: 20),
                AppCard(
                  child: Column(
                    children: [
                      InfoRow('Pickup',
                          '${Formatters.shortDate(booking.pickupDate)}, '
                          '${Formatters.time(booking.pickupHour, booking.pickupMinute)}'),
                      InfoRow('Vehicle', booking.vehicle.name),
                      InfoRow('Total fare', Formatters.rupees(booking.fare.total),
                          bold: true),
                    ],
                  ),
                ),
                const Spacer(),
                PrimaryButton(
                  label: 'Track booking',
                  icon: Icons.near_me_outlined,
                  onPressed: () => _track(context),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => finishBookingFlow(context),
                  child: const Text('Back to home'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

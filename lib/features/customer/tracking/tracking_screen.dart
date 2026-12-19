import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/booking.dart';
import '../../../data/models/enums.dart';
import '../../../data/services/booking_service.dart';
import '../../../state/app_scope.dart';
import '../../../widgets/app_photo.dart';
import '../../../widgets/booking_widgets.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/fare_breakdown_card.dart';

/// Screen 9: Booking tracking for the customer.
///
/// It listens to the BookingService, so when the transporter updates the
/// trip the timeline changes by itself: across phones with Supabase
/// Realtime, or on the same phone in demo mode.
class TrackingScreen extends StatelessWidget {
  const TrackingScreen({super.key, required this.bookingId});
  final String bookingId;

  Future<void> _cancel(BuildContext context, Booking booking) async {
    final bookings = AppScope.of(context).bookings;
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Why are you cancelling?'),
        children: [
          for (final r in const [
            'Plans changed',
            'Booked by mistake',
            'Pickup time does not suit me',
            'Other reason',
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, r),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(r),
              ),
            ),
        ],
      ),
    );
    if (reason == null) return;
    try {
      await bookings.cancelBooking(booking.id, reason);
      if (context.mounted) showMessage(context, 'Booking cancelled');
    } on BookingException catch (e) {
      if (context.mounted) showMessage(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = AppScope.of(context).bookings;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final b = service.bookingById(bookingId);
        if (b == null) {
          return const Scaffold(body: Center(child: Text('Booking not found')));
        }
        final showDriverDetails =
            b.status.index >= BookingStatus.confirmed.index && b.status.isActive;
        final onTheRoad = b.status.index >= BookingStatus.approachingPickup.index &&
            b.status.index <= BookingStatus.reachedDestination.index;
        return Scaffold(
          appBar: AppBar(title: Text(b.bookingNumber)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              _StatusHeader(booking: b),
              const SizedBox(height: 16),
              if (b.status == BookingStatus.rejectedByTransporter) ...[
                const MockNotice(
                  'The transporter declined this request. You have not been '
                  'charged. Please book again to choose another vehicle.',
                  title: 'Declined',
                ),
                const SizedBox(height: 16),
              ],
              if (onTheRoad) ...[
                const _LiveLocationPlaceholder(),
                const SizedBox(height: 16),
              ],
              const SectionTitle('Progress'),
              AppCard(child: StatusTimeline(booking: b)),
              const SizedBox(height: 16),
              const SectionTitle('Transporter'),
              AppCard(
                child: Column(
                  children: [
                    InfoRow('Company', b.listing.transporterName),
                    InfoRow('Vehicle', b.vehicle.name),
                    InfoRow(
                      'Vehicle no.',
                      // Full number shown only once the trip is confirmed.
                      showDriverDetails
                          ? b.listing.registrationNumber
                          : b.listing.maskedRegistration,
                    ),
                    if (showDriverDetails) InfoRow('Driver', b.listing.driverName),
                    const SizedBox(height: 10),
                    const Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(onPressed: null, child: Text('Call')),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(onPressed: null, child: Text('Chat')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Masked calling and in-app chat (your number stays '
                      'private) arrive in Phase 3.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SectionTitle('Route'),
              AppCard(
                child: RouteSummary(
                  pickup: b.pickup,
                  destination: b.destination,
                  stops: b.stops,
                  showDetails: true,
                ),
              ),
              if (b.loadingPhotoPaths.isNotEmpty ||
                  b.deliveryProofPaths.isNotEmpty) ...[
                const SizedBox(height: 16),
                const SectionTitle('Photos from the transporter'),
                PhotoStrip(paths: [...b.loadingPhotoPaths, ...b.deliveryProofPaths]),
              ],
              const SizedBox(height: 16),
              const SectionTitle('Fare'),
              FareBreakdownCard(fare: b.fare),
              const SizedBox(height: 6),
              Text('Payment: ${b.paymentMethod.label}',
                  style: const TextStyle(fontSize: 12.5)),
              if (b.status.canCustomerCancel) ...[
                const SizedBox(height: 20),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                  ),
                  onPressed: () => _cancel(context, b),
                  child: const Text('Cancel booking'),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Free cancellation before loading. Configurable '
                  'cancellation charges and refunds come with online payments '
                  'in Phase 3.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final color = statusColor(b.status);
    return AppCard(
      color: color.withValues(alpha: 0.08),
      borderColor: color.withValues(alpha: 0.3),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color,
            child: Icon(
              b.status == BookingStatus.delivered
                  ? Icons.check
                  : b.status.isFinished
                      ? Icons.close
                      : Icons.local_shipping,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.status.label,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: AppColors.textPrimary)),
                Text(
                  'Pickup ${Formatters.date(b.pickupDate)}, '
                  '${Formatters.time(b.pickupHour, b.pickupMinute)}',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Placeholder where the live map will appear. Clearly NOT a real map.
class _LiveLocationPlaceholder extends StatelessWidget {
  const _LiveLocationPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: AppColors.infoLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.map_outlined, size: 40, color: AppColors.info),
              SizedBox(height: 8),
              Text(
                'Live GPS tracking map',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
              Text(
                'Not available yet – arrives in Phase 3 with Google Maps.\n'
                'The stage updates on this screen are live.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal row of photo thumbnails (loading photos, delivery proof).
class PhotoStrip extends StatelessWidget {
  const PhotoStrip({super.key, required this.paths});
  final List<String> paths;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 90,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: paths.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) => ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AppPhoto(paths[i], size: 90),
        ),
      ),
    );
  }
}

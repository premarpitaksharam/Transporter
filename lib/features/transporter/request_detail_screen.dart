import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/enums.dart';
import '../../data/services/booking_service.dart';
import '../../state/app_scope.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/common_widgets.dart';
import 'trip_screen.dart';

/// Full details of a new booking request, with Accept / Decline.
/// There is deliberately NO way to propose a different price.
class RequestDetailScreen extends StatefulWidget {
  const RequestDetailScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  State<RequestDetailScreen> createState() => _RequestDetailScreenState();
}

class _RequestDetailScreenState extends State<RequestDetailScreen> {
  bool _busy = false;

  Future<void> _accept() async {
    setState(() => _busy = true);
    final bookings = AppScope.of(context).bookings;
    try {
      await bookings.acceptBooking(widget.bookingId);
      if (!mounted) return;
      showMessage(context, 'Booking accepted');
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TripScreen(bookingId: widget.bookingId),
        ),
      );
    } on BookingException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _decline() async {
    final bookings = AppScope.of(context).bookings;
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Reason for declining'),
        children: [
          for (final r in const [
            'Vehicle not available at that time',
            'Vehicle under maintenance',
            'Route not serviceable',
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
    if (reason == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await bookings.rejectBooking(widget.bookingId, reason);
      if (!mounted) return;
      showMessage(context, 'Request declined');
      Navigator.of(context).pop();
    } on BookingException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = AppScope.of(context).bookings.bookingById(widget.bookingId)!;
    final canRespond = b.status == BookingStatus.assigned;
    return Scaffold(
      appBar: AppBar(title: Text('Request ${b.bookingNumber}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          AppCard(
            color: AppColors.successLight,
            borderColor: AppColors.success.withValues(alpha: 0.4),
            child: Column(
              children: [
                const Text('Fixed payment for this trip'),
                const SizedBox(height: 4),
                Text(
                  Formatters.rupees(b.fare.transporterPayout),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Set by the platform · not negotiable · after platform commission',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('Pickup & delivery'),
          AppCard(
            child: Column(
              children: [
                RouteSummary(
                  pickup: b.pickup,
                  destination: b.destination,
                  stops: b.stops,
                  showDetails: true,
                ),
                const Divider(height: 24),
                InfoRow('Pickup time',
                    '${Formatters.date(b.pickupDate)}, ${Formatters.time(b.pickupHour, b.pickupMinute)}'),
                InfoRow('Distance', Formatters.distanceKm(b.fare.distanceKm)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('Goods'),
          AppCard(
            child: Column(
              children: [
                for (final item in b.items)
                  InfoRow(
                    '${item.quantity} × ${item.name}',
                    '${item.goodsType.label}\n${item.dimensionsText}\n${item.weightText}',
                  ),
                const Divider(height: 20),
                InfoRow('Total weight', Formatters.weightKg(b.totalWeightKg)),
                InfoRow('Loading help', b.needsLoadingHelp ? 'Required' : 'No'),
                InfoRow('Unloading help', b.needsUnloadingHelp ? 'Required' : 'No'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('Vehicle'),
          AppCard(
            child: Column(
              children: [
                InfoRow('Category', b.vehicle.name),
                InfoRow('Registration', b.listing.registrationNumber),
                InfoRow('Driver', b.listing.driverName),
              ],
            ),
          ),
          if (!canRespond) ...[
            const SizedBox(height: 16),
            AppCard(child: Text('This request is now: ${b.status.label}')),
          ],
        ],
      ),
      bottomNavigationBar: canRespond
          ? BottomActionBar(
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : _decline,
                      child: const Text('Decline'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      label: 'Accept booking',
                      isLoading: _busy,
                      color: AppColors.success,
                      onPressed: _accept,
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }
}

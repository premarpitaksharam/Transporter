import 'package:material_ui/material_ui.dart';

import '../../data/models/booking.dart';
import '../../data/models/enums.dart';
import '../../state/app_scope.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/common_widgets.dart';
import 'request_detail_screen.dart';
import 'trip_screen.dart';

/// All of the transporter's trips: current and completed.
class TransporterTripsScreen extends StatelessWidget {
  const TransporterTripsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final profileId = scope.session.user!.transporterProfileId!;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Trips'),
          bottom: const TabBar(tabs: [Tab(text: 'Current'), Tab(text: 'Completed')]),
        ),
        body: ListenableBuilder(
          listenable: scope.bookings,
          builder: (context, _) {
            final all = scope.bookings.bookingsForTransporter(profileId);
            return TabBarView(
              children: [
                _TripList(all.where((b) => b.status.isActive).toList()),
                _TripList(all.where((b) => b.status.isFinished).toList()),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TripList extends StatelessWidget {
  const _TripList(this.bookings);
  final List<Booking> bookings;

  @override
  Widget build(BuildContext context) {
    if (bookings.isEmpty) {
      return const EmptyState(
        icon: Icons.route_outlined,
        title: 'No trips here',
        message: 'Accepted and completed trips are listed here.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: bookings.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final b = bookings[i];
        return BookingCard(
          booking: b,
          showPayout: true,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => b.status == BookingStatus.assigned
                  ? RequestDetailScreen(bookingId: b.id)
                  : TripScreen(bookingId: b.id),
            ),
          ),
        );
      },
    );
  }
}

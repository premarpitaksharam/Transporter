import 'package:material_ui/material_ui.dart';

import '../../../data/models/booking.dart';
import '../../../state/app_scope.dart';
import '../../../widgets/booking_widgets.dart';
import '../../../widgets/common_widgets.dart';
import 'tracking_screen.dart';

/// My Bookings: current bookings and booking history in two tabs.
class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final userId = scope.session.user!.id;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Bookings'),
          bottom: const TabBar(tabs: [Tab(text: 'Current'), Tab(text: 'History')]),
        ),
        body: ListenableBuilder(
          listenable: scope.bookings,
          builder: (context, _) {
            final all = scope.bookings.bookingsForCustomer(userId);
            return TabBarView(
              children: [
                _BookingList(
                  bookings: all.where((b) => b.status.isActive).toList(),
                  emptyTitle: 'No current bookings',
                  emptyMessage: 'Book a vehicle from the Home tab.',
                ),
                _BookingList(
                  bookings: all.where((b) => b.status.isFinished).toList(),
                  emptyTitle: 'No past bookings yet',
                  emptyMessage: 'Completed and cancelled bookings appear here.',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BookingList extends StatelessWidget {
  const _BookingList({
    required this.bookings,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final List<Booking> bookings;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (bookings.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_outlined,
        title: emptyTitle,
        message: emptyMessage,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: bookings.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) => BookingCard(
        booking: bookings[i],
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TrackingScreen(bookingId: bookings[i].id),
          ),
        ),
      ),
    );
  }
}

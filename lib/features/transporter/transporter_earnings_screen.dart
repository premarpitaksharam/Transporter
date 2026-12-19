import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/enums.dart';
import '../../state/app_scope.dart';
import '../../widgets/common_widgets.dart';

/// Earnings from completed trips and (later) payout history.
class TransporterEarningsScreen extends StatelessWidget {
  const TransporterEarningsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final profileId = scope.session.user!.transporterProfileId!;
    return Scaffold(
      appBar: AppBar(title: const Text('Earnings')),
      body: ListenableBuilder(
        listenable: scope.bookings,
        builder: (context, _) {
          final completed = scope.bookings
              .bookingsForTransporter(profileId)
              .where((b) => b.status == BookingStatus.delivered)
              .toList();
          final total =
              completed.fold<double>(0, (s, b) => s + b.fare.transporterPayout);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              AppCard(
                color: AppColors.navy,
                borderColor: AppColors.navy,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total earned',
                        style: TextStyle(color: Color(0xFFB8C6DB))),
                    const SizedBox(height: 4),
                    Text(
                      Formatters.rupees(total),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'From ${completed.length} completed '
                      '${completed.length == 1 ? 'trip' : 'trips'}',
                      style: const TextStyle(color: Color(0xFFB8C6DB)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionTitle('Completed trips'),
              if (completed.isEmpty)
                const AppCard(child: Text('No completed trips yet.'))
              else
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final b in completed)
                        ListTile(
                          title: Text(
                            '${b.pickup.name} → ${b.destination.name}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${b.bookingNumber} · ${Formatters.shortDate(b.pickupDate)}'
                            '${b.isSample ? ' · sample' : ''}',
                          ),
                          trailing: Text(
                            Formatters.rupees(b.fare.transporterPayout),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.success,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              const SectionTitle('Payment history'),
              const MockNotice(
                'Bank payouts, payout history and downloadable statements '
                'arrive with the payment gateway in Phase 3. Amounts shown are '
                'after a sample 10% platform commission.',
                title: 'Not yet available',
              ),
            ],
          );
        },
      ),
    );
  }
}

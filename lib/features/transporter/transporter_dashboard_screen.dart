import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/booking.dart';
import '../../data/models/enums.dart';
import '../../state/app_scope.dart';
import '../../widgets/common_widgets.dart';
import 'request_detail_screen.dart';
import 'trip_screen.dart';

/// Transporter dashboard: availability switch, new requests, current trips.
class TransporterDashboardScreen extends StatelessWidget {
  const TransporterDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final user = scope.session.user!;
    final profileId = user.transporterProfileId!;

    // Rebuild when either bookings or online status change.
    return ListenableBuilder(
      listenable: Listenable.merge([scope.bookings, scope.transporters]),
      builder: (context, _) {
        final vehicles = scope.transporters.listingsFor(profileId);
        final isVerified = vehicles.any((v) => v.isVerified);
        final online = scope.transporters.isOnline(profileId);
        final all = scope.bookings.bookingsForTransporter(profileId);
        final requests =
            all.where((b) => b.status == BookingStatus.assigned).toList();
        final current = all
            .where((b) =>
                b.status.index >= BookingStatus.confirmed.index &&
                b.status.isActive)
            .toList();
        final completed =
            all.where((b) => b.status == BookingStatus.delivered).toList();
        final earned =
            completed.fold<double>(0, (s, b) => s + b.fare.transporterPayout);

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Text('Namaste, ${user.name.split(' ').first}',
                  style: Theme.of(context).textTheme.headlineMedium),
              Text(user.displayName),
              const SizedBox(height: 16),
              if (!scope.transporters.isLoaded)
                const LinearProgressIndicator()
              else if (!isVerified)
                const _VerificationPendingCard()
              else
                _OnlineSwitch(
                  online: online,
                  onChanged: (v) async {
                    try {
                      await scope.transporters.setOnline(profileId, v);
                    } catch (e) {
                      if (context.mounted) {
                        showMessage(context, '$e', error: true);
                      }
                    }
                  },
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _Stat(label: 'New requests', value: '${requests.length}'),
                  const SizedBox(width: 10),
                  _Stat(label: 'Current trips', value: '${current.length}'),
                  const SizedBox(width: 10),
                  _Stat(label: 'Earned', value: Formatters.rupees(earned)),
                ],
              ),
              const SizedBox(height: 20),
              SectionTitle('Incoming requests (${requests.length})'),
              if (requests.isEmpty)
                AppCard(
                  child: Text(
                    online
                        ? 'No new requests right now. Stay online to receive bookings.'
                        : 'You are offline. Go online to receive new bookings.',
                  ),
                )
              else
                for (final b in requests) ...[
                  _RequestCard(
                    booking: b,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RequestDetailScreen(bookingId: b.id),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 8),
              SectionTitle('Current trips (${current.length})'),
              if (current.isEmpty)
                const AppCard(child: Text('No trips in progress.'))
              else
                for (final b in current) ...[
                  _RequestCard(
                    booking: b,
                    showStatus: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TripScreen(bookingId: b.id),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 8),
              if (scope.isDemo)
                const MockNotice(
                  'Requests appear here when a customer books one of your '
                  'vehicles on THIS phone (log out and log in as the demo '
                  'customer to create one).',
                )
              else
                const Text(
                  'New requests appear here by themselves while the app is '
                  'open. Push notifications come in Phase 3.',
                  style: TextStyle(fontSize: 12),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _OnlineSwitch extends StatelessWidget {
  const _OnlineSwitch({required this.online, required this.onChanged});
  final bool online;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: online ? AppColors.successLight : AppColors.surface,
      borderColor: online ? AppColors.success : AppColors.border,
      child: Row(
        children: [
          Icon(
            online ? Icons.wifi_tethering : Icons.wifi_tethering_off,
            color: online ? AppColors.success : AppColors.textMuted,
            size: 30,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  online ? 'You are online' : 'You are offline',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  online
                      ? 'Customers can book your vehicles'
                      : 'Your vehicles are hidden from customers',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 1.15,
            child: Switch(
              value: online,
              activeThumbColor: AppColors.success,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerificationPendingCard extends StatelessWidget {
  const _VerificationPendingCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.warningLight,
      borderColor: AppColors.warning.withValues(alpha: 0.5),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.hourglass_top, color: Color(0xFF8A6400)),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Verification pending',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'You cannot go online or receive bookings until your KYC, '
                  'vehicles and documents are approved by our team. Uploading '
                  'vehicles and documents in the app comes in a later update.',
                  style: TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              child: Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  color: AppColors.navy,
                ),
              ),
            ),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

/// A booking as seen by the transporter: route, goods and FIXED payout.
class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.booking,
    required this.onTap,
    this.showStatus = false,
  });

  final Booking booking;
  final VoidCallback onTap;
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${b.pickup.name} → ${b.destination.name}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (showStatus)
                Pill(b.status.label, color: AppColors.orange)
              else if (b.isSample)
                const Pill('Sample', color: Color(0xFF8A6400)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${Formatters.date(b.pickupDate)}, '
            '${Formatters.time(b.pickupHour, b.pickupMinute)} · '
            '${Formatters.distanceKm(b.fare.distanceKm)}',
            style: const TextStyle(fontSize: 12.5),
          ),
          const SizedBox(height: 4),
          Text(
            '${b.vehicle.name} (${b.listing.registrationNumber}) · '
            '${b.goodsSummary}, ${Formatters.weightKg(b.totalWeightKg)}',
            style: const TextStyle(fontSize: 12.5),
          ),
          const Divider(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text('Fixed payment', overflow: TextOverflow.ellipsis),
              ),
              Text(
                Formatters.rupees(b.fare.transporterPayout),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: AppColors.success,
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ],
      ),
    );
  }
}

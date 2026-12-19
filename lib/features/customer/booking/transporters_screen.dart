import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/fare.dart';
import '../../../data/models/transporter_listing.dart';
import '../../../data/models/vehicle_category.dart';
import '../../../data/services/fare_service.dart';
import '../../../state/app_scope.dart';
import '../../../state/booking_draft.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/vehicle_illustration.dart';
import 'cargo_details_screen.dart';
import 'fare_screen.dart';

/// Screen 6: Verified transporters who can do this trip.
///
/// Only listings that pass every rule are returned by the BookingService:
/// verified transporter, valid documents, approved vehicle of the right
/// category, online, serves both cities, works that day, not already booked.
class TransportersScreen extends StatefulWidget {
  const TransportersScreen({super.key, required this.draft});
  final BookingDraft draft;

  @override
  State<TransportersScreen> createState() => _TransportersScreenState();
}

class _TransportersScreenState extends State<TransportersScreen> {
  Future<(List<TransporterListing>, FareBreakdown)>? _future;

  BookingDraft get d => widget.draft;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Start loading only once (this method can be called more than once).
    _future ??= _load();
  }

  /// Loads transporters and the fare at the same time.
  Future<(List<TransporterListing>, FareBreakdown)> _load() async {
    final scope = AppScope.of(context);
    final listingsFuture = scope.bookings.findAvailableTransporters(
      vehicle: d.vehicle!,
      pickup: d.pickup!,
      destination: d.destination!,
      pickupDate: d.pickupDate!,
    );
    final fareFuture = scope.fares.quote(FareRequest(
      vehicle: d.vehicle!,
      pickup: d.pickup!,
      destination: d.destination!,
      stops: d.stops,
      items: d.items,
      needsLoadingHelp: d.needsLoadingHelp,
      needsUnloadingHelp: d.needsUnloadingHelp,
    ));
    return (await listingsFuture, await fareFuture);
  }

  void _select(TransporterListing listing, FareBreakdown fare) {
    d.selectListing(listing);
    d.setFare(fare);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => FareScreen(draft: d)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Book transport')),
      body: FutureBuilder(
        future: _future,
        builder: (context, snapshot) {
          final header = StepHeader(
            step: 4,
            total: bookingSteps,
            title: 'Available transporters',
            subtitle: '${d.vehicle!.name} · ${Formatters.date(d.pickupDate!)}',
          );

          if (snapshot.connectionState != ConnectionState.done) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                header,
                const SizedBox(height: 60),
                const Center(child: CircularProgressIndicator()),
                const SizedBox(height: 16),
                const Center(child: Text('Finding verified transporters near you…')),
              ],
            );
          }
          if (snapshot.hasError) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                header,
                EmptyState(
                  icon: Icons.cloud_off,
                  title: 'Something went wrong',
                  message: '${snapshot.error}',
                  action: OutlinedButton(
                    onPressed: () => setState(() => _future = _load()),
                    child: const Text('Try again'),
                  ),
                ),
              ],
            );
          }

          final (listings, fare) = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              header,
              const SizedBox(height: 16),
              if (listings.isEmpty)
                EmptyState(
                  icon: Icons.local_shipping_outlined,
                  title: 'No vehicle available',
                  message: 'No verified ${d.vehicle!.name} is free on this '
                      'date for this route. Try another date or choose a '
                      'larger vehicle.',
                  action: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Choose another vehicle'),
                  ),
                )
              else ...[
                Text(
                  '${listings.length} verified ${listings.length == 1 ? 'vehicle' : 'vehicles'} '
                  'available · same fixed fare for all',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                for (final l in listings) ...[
                  _TransporterCard(
                    listing: l,
                    vehicle: d.vehicle!,
                    fare: fare,
                    pickupDate: d.pickupDate!,
                    pickupHour: d.pickupHour!,
                    pickupMinute: d.pickupMinute!,
                    onSelect: () => _select(l, fare),
                  ),
                  const SizedBox(height: 12),
                ],
                if (AppScope.of(context).isDemo)
                  const MockNotice(
                    'These transporters are fictional sample data.',
                    title: 'Sample data',
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _TransporterCard extends StatelessWidget {
  const _TransporterCard({
    required this.listing,
    required this.vehicle,
    required this.fare,
    required this.pickupDate,
    required this.pickupHour,
    required this.pickupMinute,
    required this.onSelect,
  });

  final TransporterListing listing;
  final VehicleCategory vehicle;
  final FareBreakdown fare;
  final DateTime pickupDate;
  final int pickupHour;
  final int pickupMinute;
  final VoidCallback onSelect;

  /// When the vehicle can be at the pickup point.
  String get _pickupText {
    final now = DateTime.now();
    final requested = DateTime(pickupDate.year, pickupDate.month,
        pickupDate.day, pickupHour, pickupMinute);
    final earliest = now.add(Duration(minutes: listing.minutesAway));
    final at = earliest.isAfter(requested) ? earliest : requested;
    final sameDay = at.year == now.year && at.month == now.month && at.day == now.day;
    final day = sameDay ? 'Today' : Formatters.shortDate(at);
    return '$day, ${Formatters.time(at.hour, at.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final l = listing;
    return AppCard(
      onTap: onSelect,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VehicleIllustration(vehicle: vehicle, height: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.transporterName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15.5,
                            color: AppColors.textPrimary)),
                    Text('${vehicle.name} · ${l.maskedRegistration}',
                        style: const TextStyle(fontSize: 12.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              const Pill('RC & documents verified',
                  color: AppColors.success, icon: Icons.verified),
              Pill(
                  l.rating == 0
                      ? 'No ratings yet · ${l.tripsCompleted} trips'
                      : '${l.rating.toStringAsFixed(1)} ★ · ${l.tripsCompleted} trips',
                  color: AppColors.navyLight),
              Pill(
                l.transporterType == TransporterType.individual
                    ? 'Owner-driver'
                    : 'Fleet operator',
                color: AppColors.textSecondary,
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('About ${l.minutesAway} min away',
                        style: const TextStyle(fontSize: 12)),
                    Text('Pickup: $_pickupText',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Fixed fare', style: TextStyle(fontSize: 12)),
                  Text(Formatters.rupees(fare.total),
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: AppColors.navy)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onSelect,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
              child: const Text('Select'),
            ),
          ),
        ],
      ),
    );
  }
}

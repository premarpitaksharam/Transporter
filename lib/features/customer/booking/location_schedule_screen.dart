import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/geo_utils.dart';
import '../../../data/models/place.dart';
import '../../../state/booking_draft.dart';
import '../../../widgets/common_widgets.dart';
import '../home/location_picker_screen.dart';
import 'cargo_details_screen.dart';
import 'vehicle_recommendation_screen.dart';

/// Screen 4: Confirm pickup, destination, optional stops and schedule.
class LocationScheduleScreen extends StatefulWidget {
  const LocationScheduleScreen({super.key, required this.draft});
  final BookingDraft draft;

  @override
  State<LocationScheduleScreen> createState() => _LocationScheduleScreenState();
}

class _LocationScheduleScreenState extends State<LocationScheduleScreen> {
  static const _maxStops = 3;

  BookingDraft get d => widget.draft;

  late final _pickupDetails = TextEditingController(text: d.pickup?.details);
  late final _dropDetails = TextEditingController(text: d.destination?.details);

  @override
  void dispose() {
    _pickupDetails.dispose();
    _dropDetails.dispose();
    super.dispose();
  }

  Future<Place?> _choose(String title, {Place? exclude}) =>
      Navigator.of(context).push<Place>(
        MaterialPageRoute(
          builder: (_) => LocationPickerScreen(title: title, exclude: exclude),
        ),
      );

  Future<void> _changePickup() async {
    final p = await _choose('Pickup location', exclude: d.destination);
    if (p != null) setState(() => d.setPickup(p));
  }

  Future<void> _changeDrop() async {
    final p = await _choose('Delivery location', exclude: d.pickup);
    if (p != null) setState(() => d.setDestination(p));
  }

  Future<void> _addStop() async {
    final p = await _choose('Add a stop');
    if (p != null) setState(() => d.addStop(p));
  }

  Future<void> _changeDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: d.pickupDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 30)),
    );
    if (date != null) {
      setState(() => d.setSchedule(date, d.pickupHour!, d.pickupMinute!));
    }
  }

  Future<void> _changeTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: d.pickupHour!, minute: d.pickupMinute!),
    );
    if (t != null) setState(() => d.setSchedule(d.pickupDate!, t.hour, t.minute));
  }

  double get _estimatedKm {
    final route = [d.pickup!, ...d.stops, d.destination!];
    var km = 0.0;
    for (var i = 0; i < route.length - 1; i++) {
      km += GeoUtils.estimatedRoadKm(
          route[i].lat, route[i].lng, route[i + 1].lat, route[i + 1].lng);
    }
    return km;
  }

  void _continue() {
    final when = DateTime(d.pickupDate!.year, d.pickupDate!.month,
        d.pickupDate!.day, d.pickupHour!, d.pickupMinute!);
    if (when.isBefore(DateTime.now().add(const Duration(minutes: 30)))) {
      showMessage(context, 'Pickup time must be at least 30 minutes from now',
          error: true);
      return;
    }
    // Save building/floor/landmark details onto the places.
    d.pickup = d.pickup!.withDetails(_pickupDetails.text.trim());
    d.destination = d.destination!.withDetails(_dropDetails.text.trim());
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VehicleRecommendationScreen(draft: d),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Book transport')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          const StepHeader(
            step: 2,
            total: bookingSteps,
            title: 'Route & schedule',
            subtitle: 'Check the addresses and add building or floor details '
                'so the driver finds you easily.',
          ),
          const SizedBox(height: 20),
          _PlaceCard(
            label: 'PICKUP',
            color: AppColors.success,
            place: d.pickup!,
            detailsController: _pickupDetails,
            onChange: _changePickup,
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < d.stops.length; i++) ...[
            AppCard(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
              child: Row(
                children: [
                  const Icon(Icons.more_vert, color: AppColors.info),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('STOP ${i + 1}',
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.info)),
                        Text(d.stops[i].name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary)),
                        Text(d.stops[i].address,
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove stop',
                    onPressed: () => setState(() => d.removeStop(i)),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          _PlaceCard(
            label: 'DROP',
            color: AppColors.orange,
            place: d.destination!,
            detailsController: _dropDetails,
            onChange: _changeDrop,
          ),
          const SizedBox(height: 10),
          if (d.stops.length < _maxStops)
            TextButton.icon(
              onPressed: _addStop,
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Add a stop on the way (optional)'),
            ),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.route_outlined, color: AppColors.navy),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'About ${Formatters.distanceKm(_estimatedKm)} by road',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                ),
                const Pill('Estimate', color: Color(0xFF8A6400)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Distance is estimated from GPS coordinates. The exact road '
            'route arrives with Google Maps.',
            style: TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Pickup schedule'),
          Row(
            children: [
              Expanded(
                child: _ScheduleTile(
                  icon: Icons.calendar_today_outlined,
                  label: 'Date',
                  value: Formatters.date(d.pickupDate!),
                  onTap: _changeDate,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ScheduleTile(
                  icon: Icons.schedule,
                  label: 'Preferred time',
                  value: Formatters.time(d.pickupHour!, d.pickupMinute!),
                  onTap: _changeTime,
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(
          label: 'Find the right vehicle',
          icon: Icons.auto_awesome,
          onPressed: _continue,
        ),
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.label,
    required this.color,
    required this.place,
    required this.detailsController,
    required this.onChange,
  });

  final String label;
  final Color color;
  final Place place;
  final TextEditingController detailsController;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.circle, size: 12, color: color),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700, color: color)),
              const Spacer(),
              TextButton(onPressed: onChange, child: const Text('Change')),
            ],
          ),
          Text(place.name,
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: AppColors.textPrimary)),
          Text(place.address),
          const SizedBox(height: 4),
          Text('GPS: ${place.gpsText}', style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 12),
          TextField(
            controller: detailsController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Building, floor, landmark (optional)',
              isDense: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  const _ScheduleTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(fontSize: 12)),
            ],
          ),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

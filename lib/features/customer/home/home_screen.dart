import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/booking.dart';
import '../../../data/models/place.dart';
import '../../../state/app_scope.dart';
import '../../../state/booking_draft.dart';
import '../../../widgets/common_widgets.dart';
import '../booking/cargo_details_screen.dart';
import '../tracking/tracking_screen.dart';
import 'location_picker_screen.dart';

/// Screen 2: Customer home.
/// Pickup, drop, date and time, then one big "Book Transport" button.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenTab});

  /// Lets the quick-action tiles switch bottom-navigation tabs.
  final ValueChanged<int> onOpenTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  BookingDraft _draft = BookingDraft();

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _pickPlace({required bool isPickup}) async {
    final place = await Navigator.of(context).push<Place>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          title: isPickup ? 'Pickup location' : 'Delivery location',
          exclude: isPickup ? _draft.destination : _draft.pickup,
        ),
      ),
    );
    if (place == null) return;
    setState(() {
      isPickup ? _draft.setPickup(place) : _draft.setDestination(place);
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _draft.pickupDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 30)),
      helpText: 'Pickup date',
    );
    if (date == null) return;
    setState(() => _draft.setSchedule(
          date,
          _draft.pickupHour ?? 10,
          _draft.pickupMinute ?? 0,
        ));
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _draft.pickupHour ?? 10,
        minute: _draft.pickupMinute ?? 0,
      ),
      helpText: 'Preferred pickup time',
    );
    if (time == null) return;
    setState(() => _draft.setSchedule(
          _draft.pickupDate ?? DateTime.now(),
          time.hour,
          time.minute,
        ));
  }

  /// Returns an error message, or null if the form is complete.
  String? _validate() {
    if (_draft.pickup == null) return 'Choose a pickup location';
    if (_draft.destination == null) return 'Choose a delivery location';
    if (_draft.pickupDate == null) return 'Choose a pickup date';
    if (_draft.pickupHour == null) return 'Choose a pickup time';
    final d = _draft.pickupDate!;
    final when = DateTime(d.year, d.month, d.day, _draft.pickupHour!,
        _draft.pickupMinute!);
    if (when.isBefore(DateTime.now().add(const Duration(minutes: 30)))) {
      return 'Pickup time must be at least 30 minutes from now';
    }
    return null;
  }

  Future<void> _bookTransport() async {
    final error = _validate();
    if (error != null) {
      showMessage(context, error, error: true);
      return;
    }
    final booked = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        // The name lets the success screen close the whole booking flow.
        settings: const RouteSettings(name: CargoDetailsScreen.routeName),
        builder: (_) => CargoDetailsScreen(draft: _draft),
      ),
    );
    // After a successful booking start a fresh, empty draft.
    if (booked == true && mounted) {
      setState(() {
        _draft.dispose();
        _draft = BookingDraft();
      });
    }
  }

  void _trackLatest(List<Booking> active) {
    if (active.isEmpty) {
      widget.onOpenTab(1);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TrackingScreen(bookingId: active.first.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final user = scope.session.user!;
    final firstName = user.name.split(' ').first;

    return SafeArea(
      // Rebuild when bookings change, so the "active booking" banner updates.
      child: ListenableBuilder(
        listenable: scope.bookings,
        builder: (context, _) {
          final active = scope.bookings
              .bookingsForCustomer(user.id)
              .where((b) => b.status.isActive)
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Text('Hello, $firstName 👋',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 4),
              const Text('Where are your goods going today?',
                  style: TextStyle(fontSize: 15)),
              const SizedBox(height: 20),
              if (active.isNotEmpty) ...[
                _ActiveBookingBanner(
                  booking: active.first,
                  onTap: () => _trackLatest(active),
                ),
                const SizedBox(height: 16),
              ],
              _bookingCard(),
              const SizedBox(height: 24),
              const SectionTitle('Quick actions'),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.6,
                children: [
                  _QuickAction(
                    icon: Icons.receipt_long_outlined,
                    label: 'My Bookings',
                    onTap: () => widget.onOpenTab(1),
                  ),
                  _QuickAction(
                    icon: Icons.near_me_outlined,
                    label: 'Track Shipment',
                    onTap: () => _trackLatest(active),
                  ),
                  _QuickAction(
                    icon: Icons.history,
                    label: 'Booking History',
                    onTap: () => widget.onOpenTab(1),
                  ),
                  _QuickAction(
                    icon: Icons.person_outline,
                    label: 'Profile',
                    onTap: () => widget.onOpenTab(2),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _bookingCard() {
    final d = _draft;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _FieldTile(
            icon: Icons.trip_origin,
            iconColor: AppColors.success,
            label: 'Pickup location',
            value: d.pickup?.name,
            subValue: d.pickup?.address,
            onTap: () => _pickPlace(isPickup: true),
          ),
          const Divider(height: 1, indent: 52),
          _FieldTile(
            icon: Icons.location_on,
            iconColor: AppColors.orange,
            label: 'Delivery location',
            value: d.destination?.name,
            subValue: d.destination?.address,
            onTap: () => _pickPlace(isPickup: false),
          ),
          const Divider(height: 1, indent: 52),
          Row(
            children: [
              Expanded(
                child: _FieldTile(
                  icon: Icons.calendar_today_outlined,
                  iconColor: AppColors.navy,
                  label: 'Pickup date',
                  value: d.pickupDate == null
                      ? null
                      : Formatters.shortDate(d.pickupDate!),
                  onTap: _pickDate,
                ),
              ),
              Expanded(
                child: _FieldTile(
                  icon: Icons.schedule,
                  iconColor: AppColors.navy,
                  label: 'Pickup time',
                  value: d.pickupHour == null
                      ? null
                      : Formatters.time(d.pickupHour!, d.pickupMinute!),
                  onTap: _pickTime,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: 'Book Transport',
            icon: Icons.local_shipping_outlined,
            color: AppColors.orange,
            onPressed: _bookTransport,
          ),
        ],
      ),
    );
  }
}

/// One tappable field on the booking card (pickup, drop, date, time).
class _FieldTile extends StatelessWidget {
  const _FieldTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
    this.value,
    this.subValue,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String? value;
  final String? subValue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final empty = value == null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 2),
                  Text(
                    value ?? 'Select',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: empty ? AppColors.textMuted : AppColors.textPrimary,
                    ),
                  ),
                  if (subValue != null)
                    Text(
                      subValue!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: AppColors.navy, size: 26),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveBookingBanner extends StatelessWidget {
  const _ActiveBookingBanner({required this.booking, required this.onTap});
  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      color: AppColors.navy,
      borderColor: AppColors.navy,
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: AppColors.orange,
            child: Icon(Icons.local_shipping, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.status.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                Text(
                  '${booking.bookingNumber} · to ${booking.destination.name}',
                  style: const TextStyle(color: Color(0xFFB8C6DB), fontSize: 12.5),
                ),
              ],
            ),
          ),
          const Text('Track',
              style: TextStyle(color: AppColors.orange, fontWeight: FontWeight.w700)),
          const Icon(Icons.chevron_right, color: AppColors.orange),
        ],
      ),
    );
  }
}

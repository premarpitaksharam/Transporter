import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../data/models/booking.dart';
import '../data/models/enums.dart';
import '../data/models/place.dart';
import 'common_widgets.dart';

/// Widgets that display booking information. Shared by the customer and
/// transporter screens so both always show the same thing.

/// Pickup → stops → destination with coloured dots and a connecting line.
class RouteSummary extends StatelessWidget {
  const RouteSummary({
    super.key,
    required this.pickup,
    required this.destination,
    this.stops = const [],
    this.showDetails = false,
  });

  final Place pickup;
  final Place destination;
  final List<Place> stops;
  final bool showDetails;

  @override
  Widget build(BuildContext context) {
    final points = [pickup, ...stops, destination];
    return Column(
      children: [
        for (var i = 0; i < points.length; i++)
          _RoutePoint(
            place: points[i],
            label: i == 0
                ? 'PICKUP'
                : i == points.length - 1
                    ? 'DROP'
                    : 'STOP $i',
            color: i == 0
                ? AppColors.success
                : i == points.length - 1
                    ? AppColors.orange
                    : AppColors.info,
            isLast: i == points.length - 1,
            showDetails: showDetails,
          ),
      ],
    );
  }
}

class _RoutePoint extends StatelessWidget {
  const _RoutePoint({
    required this.place,
    required this.label,
    required this.color,
    required this.isLast,
    required this.showDetails,
  });

  final Place place;
  final String label;
  final Color color;
  final bool isLast;
  final bool showDetails;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                const SizedBox(height: 4),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [BoxShadow(color: color, blurRadius: 0, spreadRadius: 1)],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(width: 2, color: AppColors.border),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: color,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    place.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(place.address, style: const TextStyle(fontSize: 12.5)),
                  if (showDetails && place.details.isNotEmpty)
                    Text(
                      place.details,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Colour for each status, used by chips and the timeline.
Color statusColor(BookingStatus s) => switch (s) {
      BookingStatus.requested || BookingStatus.assigned => AppColors.info,
      BookingStatus.delivered => AppColors.success,
      BookingStatus.cancelled ||
      BookingStatus.rejectedByTransporter =>
        AppColors.error,
      _ => AppColors.orange,
    };

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final BookingStatus status;

  @override
  Widget build(BuildContext context) =>
      Pill(status.label, color: statusColor(status));
}

/// Vertical list of the 8 booking stages, ticking off the completed ones.
class StatusTimeline extends StatelessWidget {
  const StatusTimeline({super.key, required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final current = booking.status;

    // A cancelled / declined booking shows only what happened.
    if (current == BookingStatus.cancelled ||
        current == BookingStatus.rejectedByTransporter) {
      return Column(
        children: [
          for (final e in booking.history)
            _TimelineRow(
              title: e.status.label,
              time: e.at,
              note: e.note,
              state: e.status == current ? _Step.failed : _Step.done,
              isLast: e == booking.history.last,
            ),
        ],
      );
    }

    final currentIndex = BookingStatus.journey.indexOf(current);
    return Column(
      children: [
        for (var i = 0; i < BookingStatus.journey.length; i++)
          _TimelineRow(
            title: BookingStatus.journey[i].label,
            time: booking.timeOf(BookingStatus.journey[i]),
            state: i < currentIndex
                ? _Step.done
                : i == currentIndex
                    ? (current == BookingStatus.delivered
                        ? _Step.done
                        : _Step.current)
                    : _Step.upcoming,
            isLast: i == BookingStatus.journey.length - 1,
          ),
      ],
    );
  }
}

enum _Step { done, current, upcoming, failed }

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.title,
    required this.state,
    required this.isLast,
    this.time,
    this.note,
  });

  final String title;
  final _Step state;
  final bool isLast;
  final DateTime? time;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (state) {
      _Step.done => (AppColors.success, Icons.check),
      _Step.current => (AppColors.orange, Icons.more_horiz),
      _Step.upcoming => (AppColors.textMuted, null),
      _Step.failed => (AppColors.error, Icons.close),
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: state == _Step.upcoming ? AppColors.surface : color,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
                child: icon == null
                    ? null
                    : Icon(icon, size: 15, color: Colors.white),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: state == _Step.done
                        ? AppColors.success
                        : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18, top: 3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: state == _Step.current
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: state == _Step.upcoming
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (time != null)
                    Text(
                      '${Formatters.shortDate(time!)}, '
                      '${Formatters.time(time!.hour, time!.minute)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  if (note != null)
                    Text(note!, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact booking card for lists.
class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    required this.onTap,
    this.showPayout = false,
  });

  final Booking booking;
  final VoidCallback onTap;

  /// Transporters see their fixed payout instead of the customer price.
  final bool showPayout;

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
                  b.bookingNumber,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              StatusChip(b.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${Formatters.date(b.pickupDate)} · '
            '${Formatters.time(b.pickupHour, b.pickupMinute)}',
            style: const TextStyle(fontSize: 12.5),
          ),
          const Divider(height: 24),
          RouteSummary(pickup: b.pickup, destination: b.destination, stops: b.stops),
          const Divider(height: 24),
          Row(
            children: [
              const Icon(Icons.local_shipping_outlined,
                  size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${b.vehicle.name} · ${b.goodsSummary}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                Formatters.rupees(
                  showPayout ? b.fare.transporterPayout : b.fare.total,
                ),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          if (b.isSample) ...[
            const SizedBox(height: 8),
            const Pill('Sample data', color: Color(0xFF8A6400)),
          ],
        ],
      ),
    );
  }
}

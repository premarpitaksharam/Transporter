import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../data/models/fare.dart';
import 'common_widgets.dart';

/// The full price breakdown. Used on the fare screen, the confirmation
/// screen and the booking details, so the customer always sees the same.
class FareBreakdownCard extends StatelessWidget {
  const FareBreakdownCard({super.key, required this.fare});
  final FareBreakdown fare;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in fare.lines) ...[
            InfoRow(line.label, Formatters.rupees(line.amount)),
            if (line.note != null)
              Text(line.note!, style: const TextStyle(fontSize: 11.5)),
          ],
          const Divider(height: 20),
          InfoRow('Subtotal', Formatters.rupees(fare.subtotal)),
          InfoRow(fare.taxLabel, Formatters.rupees(fare.tax)),
          const Divider(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total payable',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                Formatters.rupees(fare.total),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'For ${Formatters.distanceKm(fare.distanceKm)}'
            '${fare.isDistanceEstimated ? ' (estimated distance)' : ''}',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

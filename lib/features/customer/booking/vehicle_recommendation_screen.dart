import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/vehicle_category.dart';
import '../../../domain/vehicle_recommender.dart';
import '../../../state/app_scope.dart';
import '../../../state/booking_draft.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/vehicle_illustration.dart';
import 'cargo_details_screen.dart';
import 'transporters_screen.dart';

/// Screen 5: The app chooses the smallest safe vehicle for the cargo.
///
/// The customer never has to know truck types. The logic lives in
/// `lib/domain/vehicle_recommender.dart` (no Flutter code there, so it is
/// unit-tested and can later also run on the server).
class VehicleRecommendationScreen extends StatefulWidget {
  const VehicleRecommendationScreen({super.key, required this.draft});
  final BookingDraft draft;

  @override
  State<VehicleRecommendationScreen> createState() =>
      _VehicleRecommendationScreenState();
}

class _VehicleRecommendationScreenState
    extends State<VehicleRecommendationScreen> {
  static const _recommender = VehicleRecommender();

  late final RecommendationResult _result = _recommender.recommend(
      widget.draft.items, AppScope.of(context).catalog.vehicleCategories);

  late VehicleCategory? _selected = _initialSelection();
  bool _showAll = false;

  VehicleCategory? _initialSelection() {
    final previous = widget.draft.vehicle;
    if (previous != null && _result.suitable.any((v) => v.id == previous.id)) {
      return previous;
    }
    return _result.recommended;
  }

  void _backToCargo() => Navigator.of(context)
      .popUntil(ModalRoute.withName(CargoDetailsScreen.routeName));

  void _continue() {
    widget.draft.selectVehicle(_selected!);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TransportersScreen(draft: widget.draft),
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
            step: 3,
            total: bookingSteps,
            title: 'Recommended vehicle',
            subtitle: 'Chosen from the weight, size and type of your goods.',
          ),
          const SizedBox(height: 20),
          if (_result.needsClarification)
            _clarificationView()
          else if (_result.recommended == null)
            _noVehicleView()
          else
            ..._recommendationView(),
        ],
      ),
      bottomNavigationBar: _selected == null
          ? null
          : BottomActionBar(
              child: PrimaryButton(
                label: 'Find available transporters',
                onPressed: _continue,
              ),
            ),
    );
  }

  Widget _clarificationView() {
    return AppCard(
      color: AppColors.warningLight,
      borderColor: AppColors.warning.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.help_outline, color: Color(0xFF8A6400)),
              SizedBox(width: 8),
              Text(
                'Please check your details',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'We would rather ask than recommend the wrong vehicle:',
          ),
          const SizedBox(height: 8),
          for (final q in _result.clarifications)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text('•  $q',
                  style: const TextStyle(color: AppColors.textPrimary)),
            ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _backToCargo,
            child: const Text('Edit goods details'),
          ),
        ],
      ),
    );
  }

  Widget _noVehicleView() {
    final s = _result.summary!;
    return EmptyState(
      icon: Icons.warning_amber_rounded,
      title: 'Too large for a single vehicle',
      message: 'Your goods (${Formatters.weightKg(s.totalWeightKg)}, '
          '${s.totalVolumeM3.toStringAsFixed(1)} m³) cannot be carried '
          'safely by any one vehicle we offer. Please split them into '
          'separate bookings, or contact support for a multi-vehicle move.',
      action: OutlinedButton(
        onPressed: _backToCargo,
        child: const Text('Edit goods details'),
      ),
    );
  }

  List<Widget> _recommendationView() {
    final recommended = _result.recommended!;
    final others = _result.suitable.skip(1).toList();
    final visibleOthers = _showAll ? others : others.take(3).toList();
    // Smaller vehicles that were ruled out (they come before the
    // recommended one in the smallest-first order).
    final smallerRejected = _result.rejected
        .where((r) => r.vehicle.payloadKg <= recommended.payloadKg)
        .toList();

    return [
      _CargoSummaryBar(summary: _result.summary!),
      const SizedBox(height: 16),
      _VehicleOption(
        vehicle: recommended,
        isRecommended: true,
        selected: _selected?.id == recommended.id,
        onTap: () => setState(() => _selected = recommended),
        reason: _recommender.explain(recommended, _result.summary!),
      ),
      if (smallerRejected.isNotEmpty) ...[
        const SizedBox(height: 8),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Why not a smaller vehicle?',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            children: [
              for (final r in smallerRejected)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.block, color: AppColors.error, size: 20),
                  title: Text(r.vehicle.name),
                  subtitle: Text(r.reason),
                ),
            ],
          ),
        ),
      ],
      if (others.isNotEmpty) ...[
        const SizedBox(height: 8),
        const SectionTitle('Other suitable options (larger)'),
        for (final v in visibleOthers) ...[
          _VehicleOption(
            vehicle: v,
            selected: _selected?.id == v.id,
            onTap: () => setState(() => _selected = v),
          ),
          const SizedBox(height: 10),
        ],
        if (others.length > 3 && !_showAll)
          TextButton(
            onPressed: () => setState(() => _showAll = true),
            child: Text('Show ${others.length - 3} more'),
          ),
      ],
      const SizedBox(height: 8),
      const MockNotice(
        'Vehicle sizes are sample values. Real limits will be set by the '
        'administrator and checked against each vehicle\'s RC.',
        title: 'Sample data',
      ),
    ];
  }
}

class _CargoSummaryBar extends StatelessWidget {
  const _CargoSummaryBar({required this.summary});
  final CargoSummary summary;

  @override
  Widget build(BuildContext context) {
    Widget stat(String value, String label) => Expanded(
          child: Column(
            children: [
              Text(value,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.textPrimary)),
              Text(label, style: const TextStyle(fontSize: 11.5)),
            ],
          ),
        );
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Row(
        children: [
          stat(Formatters.weightKg(summary.totalWeightKg), 'Total weight'),
          stat('${summary.totalVolumeM3.toStringAsFixed(2)} m³', 'Volume'),
          stat('${summary.totalPieces}', 'Pieces'),
          stat(Formatters.metres(summary.longestSideM), 'Longest'),
        ],
      ),
    );
  }
}

class _VehicleOption extends StatelessWidget {
  const _VehicleOption({
    required this.vehicle,
    required this.selected,
    required this.onTap,
    this.isRecommended = false,
    this.reason,
  });

  final VehicleCategory vehicle;
  final bool selected;
  final bool isRecommended;
  final VoidCallback onTap;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final v = vehicle;
    return AppCard(
      onTap: onTap,
      borderColor: selected ? AppColors.orange : null,
      color: selected ? const Color(0xFFFFFBF6) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isRecommended) ...[
            const Pill('★ Best match for your goods',
                color: AppColors.orange),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              VehicleIllustration(vehicle: v, height: isRecommended ? 64 : 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.name,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: isRecommended ? 17 : 15,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(v.bodyType.label, style: const TextStyle(fontSize: 12.5)),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.orange : AppColors.textMuted,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Spec(Icons.fitness_center, 'Max load', Formatters.weightKg(v.payloadKg)),
              _Spec(
                Icons.straighten,
                'Inside (L×W×H)',
                '${v.lengthM} × ${v.widthM} × ${v.heightM} m',
              ),
            ],
          ),
          if (reason != null) ...[
            const Divider(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lightbulb_outline, size: 18, color: AppColors.info),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(reason!,
                      style: const TextStyle(fontSize: 13, height: 1.4)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Spec extends StatelessWidget {
  const _Spec(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11)),
                Text(value,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: AppColors.textPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

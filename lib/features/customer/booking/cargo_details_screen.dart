import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/cargo_item.dart';
import '../../../state/booking_draft.dart';
import '../../../widgets/common_widgets.dart';
import 'cargo_item_form_screen.dart';
import 'location_schedule_screen.dart';

/// Total number of steps in the booking flow (shown as "Step x of 6").
const int bookingSteps = 6;

/// Closes every booking screen and tells the home screen that the booking
/// was completed (so it can start a fresh draft).
void finishBookingFlow(BuildContext context) {
  final navigator = Navigator.of(context);
  navigator.popUntil(ModalRoute.withName(CargoDetailsScreen.routeName));
  navigator.pop(true);
}

/// Screen 3: What is being sent. Supports many items with different sizes.
class CargoDetailsScreen extends StatelessWidget {
  const CargoDetailsScreen({super.key, required this.draft});

  static const routeName = '/booking/cargo';

  final BookingDraft draft;

  Future<void> _addOrEdit(BuildContext context, {int? index}) async {
    final item = await Navigator.of(context).push<CargoItem>(
      MaterialPageRoute(
        builder: (_) => CargoItemFormScreen(
          initial: index == null ? null : draft.items[index],
        ),
      ),
    );
    if (item == null) return;
    index == null ? draft.addItem(item) : draft.replaceItem(index, item);
  }

  @override
  Widget build(BuildContext context) {
    // ListenableBuilder rebuilds this part whenever the draft changes.
    return ListenableBuilder(
      listenable: draft,
      builder: (context, _) {
        final items = draft.items;
        final totalKg = items.fold<double>(0, (s, i) => s + i.totalWeightKg);
        final totalM3 = items.fold<double>(0, (s, i) => s + i.totalVolumeM3);
        return Scaffold(
          appBar: AppBar(title: const Text('Book transport')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const StepHeader(
                step: 1,
                total: bookingSteps,
                title: 'What are you sending?',
                subtitle: 'Add each type of item with its size and weight. '
                    'This lets us pick the right vehicle for you.',
              ),
              const SizedBox(height: 20),
              if (items.isEmpty)
                AppCard(
                  onTap: () => _addOrEdit(context),
                  padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
                  child: const Column(
                    children: [
                      Icon(Icons.add_box_outlined, size: 44, color: AppColors.orange),
                      SizedBox(height: 10),
                      Text(
                        'Add your first item',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text('e.g. 10 cartons, a sofa, steel pipes'),
                    ],
                  ),
                )
              else ...[
                for (var i = 0; i < items.length; i++) ...[
                  _CargoItemCard(
                    item: items[i],
                    onEdit: () => _addOrEdit(context, index: i),
                    onDelete: () => draft.removeItem(i),
                  ),
                  const SizedBox(height: 10),
                ],
                OutlinedButton.icon(
                  onPressed: () => _addOrEdit(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add another item'),
                ),
                const SizedBox(height: 12),
                AppCard(
                  color: AppColors.infoLight,
                  borderColor: AppColors.infoLight,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.scale_outlined, color: AppColors.info),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Total: ${Formatters.weightKg(totalKg)} · '
                          '${totalM3.toStringAsFixed(2)} m³ · '
                          '${items.fold<int>(0, (s, i) => s + i.quantity)} pieces',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              const SectionTitle('Loading & unloading help'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      value: draft.needsLoadingHelp,
                      onChanged: (v) => draft.setLoadingHelp(loading: v),
                      title: const Text('Help with loading at pickup'),
                      subtitle: const Text('Driver/helper loads the goods'),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      value: draft.needsUnloadingHelp,
                      onChanged: (v) => draft.setLoadingHelp(unloading: v),
                      title: const Text('Help with unloading at destination'),
                      subtitle: const Text('Driver/helper unloads the goods'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: BottomActionBar(
            child: PrimaryButton(
              label: 'Continue',
              onPressed: items.isEmpty
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => LocationScheduleScreen(draft: draft),
                        ),
                      ),
            ),
          ),
        );
      },
    );
  }
}

class _CargoItemCard extends StatelessWidget {
  const _CargoItemCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final CargoItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onEdit,
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 52,
              height: 52,
              child: item.photoPaths.isNotEmpty
                  ? Image.file(File(item.photoPaths.first), fit: BoxFit.cover)
                  : Container(
                      color: AppColors.orangeLight,
                      child: const Icon(Icons.inventory_2_outlined,
                          color: AppColors.orange),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.quantity} × ${item.name}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text('${item.dimensionsText} · ${item.weightText}',
                    style: const TextStyle(fontSize: 12.5)),
                const SizedBox(height: 4),
                Pill(item.goodsType.label, color: AppColors.navyLight),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Remove')),
            ],
          ),
        ],
      ),
    );
  }
}

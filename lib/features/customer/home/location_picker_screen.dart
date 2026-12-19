import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/place.dart';
import '../../../state/app_scope.dart';
import '../../../widgets/common_widgets.dart';

/// Lets the customer search for and choose a location.
/// Returns the chosen [Place] with `Navigator.pop(context, place)`.
///
/// ⚠️ Searches a fixed list of sample places. Google Places Autocomplete and
/// a map pin will later allow any address in India.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key, required this.title, this.exclude});

  final String title;

  /// A place that cannot be chosen (e.g. pickup when choosing the drop).
  final Place? exclude;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  String _query = '';

  List<Place> get _results {
    final q = _query.trim().toLowerCase();
    return AppScope.of(context).catalog.places.where((p) {
      if (p.id == widget.exclude?.id) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.address.toLowerCase().contains(q) ||
          p.city.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search area, landmark or city',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: MockNotice(
              'Showing sample locations only. Google Maps search and '
              'map-pin selection arrive in a later update.',
              title: 'Sample data',
            ),
          ),
          ListTile(
            enabled: false,
            leading: const Icon(Icons.my_location),
            title: const Text('Use my current location'),
            trailing: const Pill('Later', color: AppColors.textSecondary),
          ),
          const Divider(height: 1),
          Expanded(
            child: results.isEmpty
                ? const EmptyState(
                    icon: Icons.location_off_outlined,
                    title: 'No matching location',
                    message: 'Try "Pune", "Andheri" or "Whitefield".',
                  )
                : ListView.separated(
                    itemCount: results.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, indent: 72),
                    itemBuilder: (context, i) {
                      final p = results[i];
                      return ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.infoLight,
                          child: Icon(Icons.place_outlined, color: AppColors.info),
                        ),
                        title: Text(p.name,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(p.address),
                        onTap: () => Navigator.of(context).pop(p),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

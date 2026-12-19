import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/app_user.dart';
import '../../data/models/transporter_listing.dart';
import '../../state/app_scope.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/vehicle_illustration.dart';
import '../auth/legal_documents.dart';
import '../customer/profile/profile_screen.dart';

/// Transporter account: verification status, vehicles, drivers, documents.
class TransporterAccountScreen extends StatelessWidget {
  const TransporterAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final user = scope.session.user!;
    return ListenableBuilder(
      listenable: scope.transporters,
      builder: (context, _) => _page(
        context,
        user,
        scope.transporters.listingsFor(user.transporterProfileId!),
      ),
    );
  }

  Widget _page(
      BuildContext context, AppUser user, List<TransporterListing> vehicles) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          ProfileHeader(user: user),
          const SizedBox(height: 20),
          SectionTitle('My vehicles (${vehicles.length})'),
          if (vehicles.isEmpty)
            const AppCard(
              child: Text('No vehicles registered yet.'),
            )
          else
            for (final v in vehicles) ...[
              _VehicleCard(listing: v),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 10),
          const SectionTitle('Registration & compliance'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (icon, title) in const [
                  (Icons.add_circle_outline, 'Add a vehicle (RC, permit, insurance, fitness, PUC)'),
                  (Icons.badge_outlined, 'Add a driver (licence & ID verification)'),
                  (Icons.assignment_ind_outlined, 'KYC documents (PAN, GST, address proof)'),
                  (Icons.account_balance_outlined, 'Bank account for payouts'),
                ]) ...[
                  ListTile(
                    enabled: false,
                    leading: Icon(icon),
                    title: Text(title),
                    trailing: const Pill('Later', color: AppColors.textSecondary),
                  ),
                  const Divider(height: 1),
                ],
                ListTile(
                  leading: const Icon(Icons.gavel_outlined, color: AppColors.navy),
                  title: const Text('Transporter Agreement'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showLegalDocument(
                      context, LegalDocument.transporterAgreement),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => signOutAndExit(context),
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.listing});
  final TransporterListing listing;

  @override
  Widget build(BuildContext context) {
    final category =
        AppScope.of(context).catalog.categoryById(listing.vehicleCategoryId)!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VehicleIllustration(vehicle: category, height: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(listing.registrationNumber,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                    Text(category.name, style: const TextStyle(fontSize: 12.5)),
                    Text('Driver: ${listing.driverName}',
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
              _status('Vehicle approved', listing.isVehicleApproved),
              _status('Documents valid', listing.documentsValid),
              _status('KYC verified', listing.isVerified),
            ],
          ),
        ],
      ),
    );
  }

  Widget _status(String label, bool ok) => Pill(
        label,
        color: ok ? AppColors.success : AppColors.error,
        icon: ok ? Icons.check_circle : Icons.error_outline,
      );
}

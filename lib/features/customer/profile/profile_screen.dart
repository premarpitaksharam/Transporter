import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/enums.dart';
import '../../../state/app_scope.dart';
import '../../../widgets/common_widgets.dart';
import '../../auth/legal_documents.dart';

/// Screen 10: Profile, account details and links to history, invoices etc.
/// Items that are not built yet are clearly marked with their phase.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final user = scope.session.user!;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          ProfileHeader(user: user),
          const SizedBox(height: 20),
          const SectionTitle('Account'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _DetailTile(
                  icon: Icons.person_outline,
                  title: 'Personal details',
                  subtitle: [user.name, if (user.email != null) user.email!]
                      .join(' · '),
                ),
                if (user.isBusiness) ...[
                  const Divider(height: 1),
                  _DetailTile(
                    icon: Icons.business_outlined,
                    title: 'Business details',
                    subtitle: [
                      user.businessName ?? '',
                      if (user.gstin != null) 'GSTIN ${user.gstin}',
                    ].join(' · '),
                  ),
                ],
                const Divider(height: 1),
                const _DetailTile(
                  icon: Icons.bookmark_border,
                  title: 'Saved addresses',
                  phase: 'Later',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('Bookings & payments'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                // Rebuilds when bookings change, so the count stays current.
                ListenableBuilder(
                  listenable: scope.bookings,
                  builder: (context, _) {
                    final completed = scope.bookings
                        .bookingsForCustomer(user.id)
                        .where((b) => b.status == BookingStatus.delivered)
                        .length;
                    return _DetailTile(
                      icon: Icons.history,
                      title: 'Previous bookings',
                      subtitle: '$completed completed · see the My Bookings tab',
                    );
                  },
                ),
                const Divider(height: 1),
                const _DetailTile(
                  icon: Icons.description_outlined,
                  title: 'Invoices',
                  phase: 'Phase 3',
                ),
                const Divider(height: 1),
                const _DetailTile(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Payments',
                  phase: 'Phase 3',
                ),
                const Divider(height: 1),
                const _DetailTile(
                  icon: Icons.star_border,
                  title: 'Ratings & reviews',
                  phase: 'Phase 3',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('Help & legal'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _DetailTile(
                  icon: Icons.support_agent,
                  title: 'Customer support',
                  subtitle: 'Raise a complaint or get help',
                  phase: 'Phase 3',
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.gavel_outlined,
                  title: 'Customer Terms',
                  onTap: () =>
                      showLegalDocument(context, LegalDocument.customerTerms),
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  onTap: () =>
                      showLegalDocument(context, LegalDocument.privacyPolicy),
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

/// Avatar, name, phone and account type. Also used by the transporter app.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final type = user.role == UserRole.customer
        ? user.customerType!.label
        : user.transporterType!.label;
    return AppCard(
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.navy,
            child: Text(
              user.displayName.characters.first.toUpperCase(),
              style: const TextStyle(
                  color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.displayName,
                    style: Theme.of(context).textTheme.titleLarge),
                Text(Formatters.phone(user.phone)),
                const SizedBox(height: 6),
                Pill(type, color: AppColors.navyLight),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.phase,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  /// If set, the feature is not built yet and shows e.g. "Phase 3".
  final String? phase;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.navy),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: phase != null
          ? Pill(phase!, color: AppColors.textSecondary)
          : onTap != null
              ? const Icon(Icons.chevron_right)
              : null,
      onTap: phase != null ? null : onTap,
    );
  }
}

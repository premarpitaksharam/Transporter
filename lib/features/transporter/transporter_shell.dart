import 'package:material_ui/material_ui.dart';

import 'transporter_account_screen.dart';
import 'transporter_dashboard_screen.dart';
import 'transporter_earnings_screen.dart';
import 'transporter_trips_screen.dart';

/// The transporter's main frame with a bottom navigation bar.
class TransporterShell extends StatefulWidget {
  const TransporterShell({super.key});

  @override
  State<TransporterShell> createState() => _TransporterShellState();
}

class _TransporterShellState extends State<TransporterShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [
          TransporterDashboardScreen(),
          TransporterTripsScreen(),
          TransporterEarningsScreen(),
          TransporterAccountScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'Trips',
          ),
          NavigationDestination(
            icon: Icon(Icons.currency_rupee),
            label: 'Earnings',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Account',
          ),
        ],
      ),
    );
  }
}

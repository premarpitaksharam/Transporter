import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'data/models/app_user.dart';
import 'data/models/enums.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/splash_screen.dart';
import 'features/customer/home/customer_shell.dart';
import 'features/transporter/transporter_shell.dart';
import 'state/app_scope.dart';

class TransporterApp extends StatelessWidget {
  const TransporterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Transporter',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const SplashScreen(),
    );
  }
}

/// Log out and go back to the login screen.
Future<void> signOutAndExit(BuildContext context) async {
  final scope = AppScope.of(context);
  await scope.auth.signOut();
  if (!context.mounted) return;
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    (route) => false,
  );
  // After leaving, because the old screens need a signed-in user to draw.
  WidgetsBinding.instance.addPostFrameCallback((_) => scope.session.signOut());
}

/// After login, open the right part of the app for the user's role and
/// clear the login screens from the back stack.
void openHomeFor(BuildContext context, AppUser user) {
  final Widget home = user.role == UserRole.customer
      ? const CustomerShell()
      : const TransporterShell();
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => home),
    (route) => false,
  );
}

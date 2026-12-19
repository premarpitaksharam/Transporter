import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../core/theme/app_colors.dart';
import '../../state/app_scope.dart';
import '../../widgets/app_logo.dart';
import 'onboarding_screen.dart';

/// Screen 1a: Branded splash shown while the app starts.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  Timer? _timer;
  bool _started = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _timer = Timer(const Duration(milliseconds: 2000), _prepare);
  }

  /// Loads the lists the app needs, then opens home if still logged in.
  Future<void> _prepare() async {
    final scope = AppScope.of(context);
    setState(() => _error = null);
    try {
      await scope.catalog.load();
      final user = await scope.auth.restoreSession();
      if (!mounted) return;
      if (user != null) {
        scope.session.signIn(user);
        openHomeFor(context, user);
        return;
      }
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => const OnboardingScreen(),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Stack(
        children: [
          // Soft decorative circles
          Positioned(
            top: -80,
            right: -60,
            child: _circle(240, AppColors.navyLight),
          ),
          Positioned(
            bottom: -100,
            left: -80,
            child: _circle(300, AppColors.navyLight.withValues(alpha: 0.6)),
          ),
          Center(
            child: FadeTransition(
              opacity: fade,
              child: ScaleTransition(
                scale: Tween(begin: 0.85, end: 1.0).animate(fade),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppLogo(size: 88),
                    SizedBox(height: 24),
                    Text(
                      'Transporter',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Goods transport, booked in minutes',
                      style: TextStyle(color: Color(0xFFB8C6DB), fontSize: 15),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 48,
            child: Center(
              child: _error != null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                        TextButton(
                          onPressed: _prepare,
                          child: const Text('Try again',
                              style: TextStyle(color: AppColors.orange)),
                        ),
                      ],
                    )
                  : const SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.orange,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circle(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

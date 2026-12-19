import 'package:material_ui/material_ui.dart';

/// All brand colours live here so the look of the whole app can be changed
/// from a single file.
class AppColors {
  AppColors._(); // Prevents creating instances: use AppColors.navy etc.

  // Primary brand colours
  static const Color navy = Color(0xFF0B2545);
  static const Color navyLight = Color(0xFF1D3B66);
  static const Color orange = Color(0xFFF77F00);
  static const Color orangeLight = Color(0xFFFFE8D1);

  // Backgrounds and surfaces
  static const Color background = Color(0xFFF4F6FA);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFE2E7EF);

  // Text
  static const Color textPrimary = Color(0xFF14213D);
  static const Color textSecondary = Color(0xFF5B6B82);
  static const Color textMuted = Color(0xFF94A3B8);

  // Status colours
  static const Color success = Color(0xFF1E9E6A);
  static const Color successLight = Color(0xFFE3F6EE);
  static const Color warning = Color(0xFFE0A100);
  static const Color warningLight = Color(0xFFFFF6DB);
  static const Color error = Color(0xFFD64545);
  static const Color errorLight = Color(0xFFFDECEC);
  static const Color info = Color(0xFF2F6FDE);
  static const Color infoLight = Color(0xFFE6EEFC);
}

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// The app's logo mark: an orange rounded square with a truck icon.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 64, this.showName = false, this.light = false});

  final double size;
  final bool showName;

  /// Use white text when placed on a dark background.
  final bool light;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.orange,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withValues(alpha: 0.35),
            blurRadius: size * 0.35,
            offset: Offset(0, size * 0.12),
          ),
        ],
      ),
      child: Icon(Icons.local_shipping_rounded, color: Colors.white, size: size * 0.56),
    );
    if (!showName) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.25),
        Text(
          'Transporter',
          style: TextStyle(
            fontSize: size * 0.45,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: light ? Colors.white : AppColors.navy,
          ),
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../data/models/enums.dart';
import '../data/models/vehicle_category.dart';

/// Draws a simple, clean side-view truck that grows with the vehicle size
/// and changes with the body type (open / closed / flatbed).
///
/// Drawing with code (CustomPainter) means no image files to manage, and it
/// looks sharp on every screen size. In Phase 2 real vehicle photos
/// uploaded by transporters can be shown alongside it.
class VehicleIllustration extends StatelessWidget {
  const VehicleIllustration({
    super.key,
    required this.vehicle,
    this.height = 72,
  });

  final VehicleCategory vehicle;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${vehicle.name} illustration',
      child: SizedBox(
        height: height,
        width: height * 1.9,
        child: CustomPaint(
          painter: _TruckPainter(vehicle.sizeClass, vehicle.bodyType),
        ),
      ),
    );
  }
}

class _TruckPainter extends CustomPainter {
  _TruckPainter(this.sizeClass, this.bodyType);

  final int sizeClass;
  final VehicleBodyType bodyType;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final margin = w * 0.04;
    final groundY = h * 0.90;
    final wheelR = h * (0.10 + sizeClass * 0.006);
    final chassisY = groundY - wheelR * 1.35;
    final cabW = w * (0.30 - sizeClass * 0.022);
    final cabH = h * 0.50;
    final cabX = w - margin - cabW;
    final bodyX = margin;
    final bodyW = cabX - bodyX - w * 0.015;

    final navy = Paint()..color = AppColors.navy;
    final navyLight = Paint()..color = AppColors.navyLight;
    final orange = Paint()..color = AppColors.orange;
    final dark = Paint()..color = const Color(0xFF2B2F36);
    final glass = Paint()..color = const Color(0xFFBFD7F2);

    // Ground shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, groundY + 2),
        width: w * 0.92,
        height: h * 0.07,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.08),
    );

    // Chassis
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(margin, chassisY, w - margin * 2, h * 0.05),
        const Radius.circular(2),
      ),
      dark,
    );

    // Cab with rounded front
    final cabRect = Rect.fromLTWH(cabX, chassisY - cabH, cabW, cabH);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        cabRect,
        topLeft: const Radius.circular(4),
        topRight: Radius.circular(cabW * 0.35),
        bottomRight: const Radius.circular(4),
      ),
      navy,
    );
    // Window
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(
          cabX + cabW * 0.38,
          cabRect.top + cabH * 0.14,
          cabW * 0.50,
          cabH * 0.34,
        ),
        topRight: Radius.circular(cabW * 0.25),
        topLeft: const Radius.circular(3),
        bottomLeft: const Radius.circular(3),
        bottomRight: const Radius.circular(3),
      ),
      glass,
    );
    // Headlight
    canvas.drawCircle(
      Offset(cabRect.right - cabW * 0.06, chassisY - cabH * 0.22),
      h * 0.025,
      Paint()..color = const Color(0xFFFFD27A),
    );

    // Cargo body
    switch (bodyType) {
      case VehicleBodyType.closed:
        final bodyH = h * (0.52 + sizeClass * 0.02).clamp(0.52, 0.66);
        final r = Rect.fromLTWH(bodyX, chassisY - bodyH, bodyW, bodyH);
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(5)),
          orange,
        );
        // Stripe
        canvas.drawRect(
          Rect.fromLTWH(r.left, r.top + bodyH * 0.62, r.width, bodyH * 0.08),
          Paint()..color = Colors.white.withValues(alpha: 0.85),
        );
        // Door line
        canvas.drawRect(
          Rect.fromLTWH(r.left + r.width * 0.06, r.top + 4, 2, bodyH - 8),
          Paint()..color = Colors.black.withValues(alpha: 0.12),
        );
      case VehicleBodyType.open:
        final wallH = h * 0.20;
        // Crates sticking out above the side wall
        final crate = h * 0.22;
        final count = 2 + (sizeClass ~/ 2);
        final gap = (bodyW - count * crate) / (count + 1);
        for (var i = 0; i < count; i++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                bodyX + gap + i * (crate + gap),
                chassisY - wallH - crate * 0.6,
                crate,
                crate,
              ),
              const Radius.circular(3),
            ),
            orange,
          );
        }
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bodyX, chassisY - wallH, bodyW, wallH),
            const Radius.circular(3),
          ),
          navyLight,
        );
      case VehicleBodyType.flatbed:
        // Flat deck with a machine on it
        canvas.drawRect(
          Rect.fromLTWH(bodyX, chassisY - h * 0.05, bodyW, h * 0.05),
          navyLight,
        );
        final mw = bodyW * 0.45, mh = h * 0.30;
        final mx = bodyX + bodyW * 0.2;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(mx, chassisY - h * 0.05 - mh, mw, mh),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFF8A96A8),
        );
        canvas.drawRect(
          Rect.fromLTWH(mx + mw * 0.6, chassisY - h * 0.05 - mh * 1.4,
              mw * 0.18, mh * 0.4),
          Paint()..color = const Color(0xFF8A96A8),
        );
    }

    // Wheels: front under the cab, one or two at the rear.
    void wheel(double cx) {
      canvas.drawCircle(Offset(cx, groundY - wheelR), wheelR, dark);
      canvas.drawCircle(
        Offset(cx, groundY - wheelR),
        wheelR * 0.42,
        Paint()..color = const Color(0xFFD5DBE3),
      );
    }

    wheel(cabX + cabW * 0.5);
    wheel(bodyX + bodyW * 0.22);
    if (sizeClass >= 4) wheel(bodyX + bodyW * 0.22 + wheelR * 2.2);
    if (sizeClass >= 6) wheel(bodyX + bodyW * 0.62);
  }

  @override
  bool shouldRepaint(_TruckPainter old) =>
      old.sizeClass != sizeClass || old.bodyType != bodyType;
}

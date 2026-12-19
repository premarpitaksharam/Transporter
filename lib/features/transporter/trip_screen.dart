import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/enums.dart';
import '../../data/services/booking_service.dart';
import '../../state/app_scope.dart';
import '../../widgets/app_photo.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/common_widgets.dart';

/// What the transporter does next at each stage of the trip.
class _TripAction {
  const _TripAction(this.label, this.help, {this.photoTitle});
  final String label;
  final String help;

  /// If set, this step asks for photos (loading photos / delivery proof).
  final String? photoTitle;
}

const _actions = {
  BookingStatus.confirmed: _TripAction(
    'Start trip to pickup',
    'Head to the pickup point. Turn-by-turn navigation opens Google Maps in Phase 3.',
  ),
  BookingStatus.approachingPickup: _TripAction(
    'Arrived · goods loaded',
    'At pickup: check the goods match the booking, load safely, and take photos.',
    photoTitle: 'Loading photos',
  ),
  BookingStatus.loaded: _TripAction(
    'Start transportation',
    'Begin the journey. Live GPS sharing with the customer starts here in Phase 3.',
  ),
  BookingStatus.inTransit: _TripAction(
    'Reached destination',
    'Confirm when you have arrived at the delivery address.',
  ),
  BookingStatus.reachedDestination: _TripAction(
    'Complete delivery',
    'Unload, then upload proof of delivery (photo of delivered goods or signed receipt).',
    photoTitle: 'Delivery proof',
  ),
};

/// Trip management for one confirmed booking.
class TripScreen extends StatefulWidget {
  const TripScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState extends State<TripScreen> {
  final List<String> _photos = [];
  bool _busy = false;

  Future<void> _addPhoto(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (file != null) setState(() => _photos.add(file.path));
    } on PlatformException catch (e) {
      if (mounted) {
        showMessage(context, 'Could not get photo: ${e.message ?? e.code}',
            error: true);
      }
    }
  }

  Future<void> _advance({bool skipPhotos = false}) async {
    final bookings = AppScope.of(context).bookings;
    final status = bookings.bookingById(widget.bookingId)!.status;
    final action = _actions[status]!;
    if (action.photoTitle != null && _photos.isEmpty && !skipPhotos) {
      showMessage(context, 'Please add at least one photo', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await bookings.advanceTrip(widget.bookingId, photoPaths: List.of(_photos));
      if (!mounted) return;
      setState(() => _photos.clear());
    } on BookingException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = AppScope.of(context).bookings;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final b = service.bookingById(widget.bookingId)!;
        final action = _actions[b.status];
        return Scaffold(
          appBar: AppBar(title: Text('Trip ${b.bookingNumber}')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              if (action != null) ...[
                AppCard(
                  color: AppColors.orangeLight,
                  borderColor: AppColors.orange.withValues(alpha: 0.4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('NEXT STEP',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.orange,
                              letterSpacing: 1)),
                      const SizedBox(height: 4),
                      Text(action.label,
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 4),
                      Text(action.help),
                    ],
                  ),
                ),
                if (action.photoTitle != null) ...[
                  const SizedBox(height: 16),
                  SectionTitle(action.photoTitle!),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final p in _photos)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: AppPhoto(p, size: 76),
                        ),
                      _AddPhotoButton(
                        icon: Icons.photo_camera_outlined,
                        label: 'Camera',
                        onTap: () => _addPhoto(ImageSource.camera),
                      ),
                      _AddPhotoButton(
                        icon: Icons.photo_library_outlined,
                        label: 'Gallery',
                        onTap: () => _addPhoto(ImageSource.gallery),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppScope.of(context).isDemo
                        ? 'Demo mode: photos are kept on this phone.'
                        : 'Photos are stored privately. Only you and this '
                            'customer can see them.',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
                const SizedBox(height: 16),
              ] else
                AppCard(
                  child: Row(
                    children: [
                      Icon(
                        b.status == BookingStatus.delivered
                            ? Icons.check_circle
                            : Icons.info_outline,
                        color: b.status == BookingStatus.delivered
                            ? AppColors.success
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          b.status == BookingStatus.delivered
                              ? 'Trip completed. ${Formatters.rupees(b.fare.transporterPayout)} added to your earnings.'
                              : b.status.label,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              const SectionTitle('Trip progress'),
              AppCard(child: StatusTimeline(booking: b)),
              const SizedBox(height: 16),
              const SectionTitle('Route'),
              AppCard(
                child: RouteSummary(
                  pickup: b.pickup,
                  destination: b.destination,
                  stops: b.stops,
                  showDetails: true,
                ),
              ),
              const SizedBox(height: 16),
              const SectionTitle('Customer'),
              AppCard(
                child: Column(
                  children: [
                    InfoRow('Name', b.customerName),
                    const InfoRow('Contact', 'Masked call in Phase 3'),
                    InfoRow('Goods', '${b.goodsSummary} · ${Formatters.weightKg(b.totalWeightKg)}'),
                    InfoRow('Fixed payment', Formatters.rupees(b.fare.transporterPayout),
                        bold: true),
                    InfoRow('Collect from customer',
                        b.paymentMethod == PaymentMethod.payOnDelivery
                            ? Formatters.rupees(b.fare.total)
                            : 'Nothing (paid online)'),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: action == null
              ? null
              : BottomActionBar(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PrimaryButton(
                        label: action.label,
                        isLoading: _busy,
                        color: AppColors.orange,
                        onPressed: _advance,
                      ),
                      if (AppScope.of(context).isDemo &&
                          action.photoTitle != null &&
                          _photos.isEmpty)
                        TextButton(
                          onPressed: _busy ? null : () => _advance(skipPhotos: true),
                          child: const Text('Skip photo (demo only)'),
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

class _AddPhotoButton extends StatelessWidget {
  const _AddPhotoButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.textSecondary),
            Text(label, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

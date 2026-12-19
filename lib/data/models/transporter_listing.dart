import 'enums.dart';

/// One vehicle offered by a transporter, as shown to the customer on the
/// "Available transporters" screen.
class TransporterListing {
  const TransporterListing({
    required this.id,
    required this.transporterProfileId,
    required this.transporterName,
    required this.transporterType,
    required this.vehicleCategoryId,
    required this.registrationNumber,
    required this.vehicleModel,
    required this.driverName,
    required this.rating,
    required this.tripsCompleted,
    required this.isVerified,
    required this.documentsValid,
    required this.isVehicleApproved,
    required this.isOnline,
    required this.serviceCities,
    required this.minutesAway,
    this.unavailableWeekdays = const [],
  });

  final String id;
  final String transporterProfileId;
  final String transporterName;
  final TransporterType transporterType;
  final String vehicleCategoryId;
  final String registrationNumber;
  final String vehicleModel;
  final String driverName;
  final double rating;
  final int tripsCompleted;

  /// Transporter KYC approved by admin.
  final bool isVerified;

  /// RC, permit, insurance, fitness, PUC all valid today.
  final bool documentsValid;

  /// This vehicle approved by admin.
  final bool isVehicleApproved;

  /// Transporter has switched themselves "online".
  final bool isOnline;

  /// Cities this vehicle serves.
  final List<String> serviceCities;

  /// Approximate time to reach the pickup point.
  final int minutesAway;

  /// Days of week (1 = Monday … 7 = Sunday) the vehicle does not work.
  final List<int> unavailableWeekdays;

  /// Masked for privacy until the booking is confirmed: "MH 12 •• 4321".
  String get maskedRegistration {
    final parts = registrationNumber.split(' ');
    if (parts.length < 4) return registrationNumber;
    return '${parts[0]} ${parts[1]} •• ${parts[3]}';
  }

  TransporterListing copyWith({bool? isOnline}) => TransporterListing(
        id: id,
        transporterProfileId: transporterProfileId,
        transporterName: transporterName,
        transporterType: transporterType,
        vehicleCategoryId: vehicleCategoryId,
        registrationNumber: registrationNumber,
        vehicleModel: vehicleModel,
        driverName: driverName,
        rating: rating,
        tripsCompleted: tripsCompleted,
        isVerified: isVerified,
        documentsValid: documentsValid,
        isVehicleApproved: isVehicleApproved,
        isOnline: isOnline ?? this.isOnline,
        serviceCities: serviceCities,
        minutesAway: minutesAway,
        unavailableWeekdays: unavailableWeekdays,
      );
}

import 'enums.dart';

/// A signed-in person. One class covers both customers and transporters;
/// the fields that do not apply to a role are simply left null.
///
/// In Phase 2 this maps to the `users` table plus `customer_profiles`,
/// `business_accounts` or `transporter_profiles` in Supabase.
class AppUser {
  const AppUser({
    required this.id,
    required this.phone,
    required this.name,
    required this.role,
    this.email,
    this.customerType,
    this.businessName,
    this.gstin,
    this.transporterType,
    this.companyName,
    this.pan,
    this.city,
    this.transporterProfileId,
  });

  /// UUID, never derived from the name or mobile number.
  final String id;
  final String phone;
  final String name;
  final UserRole role;
  final String? email;

  // Customer-only
  final CustomerType? customerType;
  final String? businessName;
  final String? gstin;

  // Transporter-only
  final TransporterType? transporterType;
  final String? companyName;
  final String? pan;
  final String? city;

  /// Links a transporter user to their vehicles/listings.
  final String? transporterProfileId;

  bool get isBusiness => customerType == CustomerType.business;

  /// Name to show on screens: business/company name where relevant.
  String get displayName => businessName ?? companyName ?? name;
}

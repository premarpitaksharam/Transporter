// ┌──────────────────────────────────────────────────────────────────────┐
// │ MOCK DATA — Phase 1 only.                                            │
// │ Fictional transporters and vehicles. Names and registration numbers │
// │ are invented. Some entries are deliberately NOT verified, offline or │
// │ have expired documents, to prove the filtering rules work: those     │
// │ must never appear to customers.                                      │
// └──────────────────────────────────────────────────────────────────────┘

import '../models/enums.dart';
import '../models/transporter_listing.dart';

/// The demo transporter account (log in as 91234 56780) owns this profile.
const String demoTransporterProfileId = 'tp-demo-fleet';

const _allCities = [
  'Mumbai', 'Pune', 'Delhi', 'Bengaluru', 'Ahmedabad', 'Surat', 'Chennai',
  'Hyderabad',
];

final List<TransporterListing> mockTransporterListings = [
  // ── Demo fleet (visible on the transporter dashboard) ───────────────────
  const TransporterListing(
    id: 'lst-01', transporterProfileId: demoTransporterProfileId,
    transporterName: 'Shree Ganesh Logistics', transporterType: TransporterType.fleet,
    vehicleCategoryId: 'veh-mini-closed', registrationNumber: 'MH 12 AB 4321',
    vehicleModel: 'Mini truck, box body', driverName: 'Ramesh Patil',
    rating: 4.8, tripsCompleted: 1240, isVerified: true, documentsValid: true,
    isVehicleApproved: true, isOnline: true, serviceCities: _allCities, minutesAway: 18,
  ),
  const TransporterListing(
    id: 'lst-02', transporterProfileId: demoTransporterProfileId,
    transporterName: 'Shree Ganesh Logistics', transporterType: TransporterType.fleet,
    vehicleCategoryId: 'veh-14ft-closed', registrationNumber: 'MH 14 CD 7788',
    vehicleModel: '14 ft LCV, container', driverName: 'Sunil Jadhav',
    rating: 4.8, tripsCompleted: 1240, isVerified: true, documentsValid: true,
    isVehicleApproved: true, isOnline: true, serviceCities: _allCities, minutesAway: 35,
  ),
  const TransporterListing(
    id: 'lst-03', transporterProfileId: demoTransporterProfileId,
    transporterName: 'Shree Ganesh Logistics', transporterType: TransporterType.fleet,
    vehicleCategoryId: 'veh-pickup', registrationNumber: 'MH 12 EF 1020',
    vehicleModel: '1.5 T pickup', driverName: 'Vijay Shinde',
    rating: 4.8, tripsCompleted: 1240, isVerified: true, documentsValid: true,
    isVehicleApproved: true, isOnline: true, serviceCities: _allCities, minutesAway: 22,
  ),

  // ── Other verified transporters ────────────────────────────────────────
  const TransporterListing(
    id: 'lst-04', transporterProfileId: 'tp-raju',
    transporterName: 'Raju Transport', transporterType: TransporterType.individual,
    vehicleCategoryId: 'veh-3w', registrationNumber: 'MH 02 GH 5566',
    vehicleModel: 'Three-wheeler cargo', driverName: 'Raju Yadav',
    rating: 4.6, tripsCompleted: 310, isVerified: true, documentsValid: true,
    isVehicleApproved: true, isOnline: true, serviceCities: ['Mumbai', 'Pune'], minutesAway: 9,
  ),
  const TransporterListing(
    id: 'lst-05', transporterProfileId: 'tp-sai',
    transporterName: 'Sai Movers', transporterType: TransporterType.individual,
    vehicleCategoryId: 'veh-mini-open', registrationNumber: 'KA 01 JK 2233',
    vehicleModel: 'Mini truck, open', driverName: 'Manjunath K',
    rating: 4.5, tripsCompleted: 540, isVerified: true, documentsValid: true,
    isVehicleApproved: true, isOnline: true, serviceCities: _allCities, minutesAway: 14,
  ),
  const TransporterListing(
    id: 'lst-06', transporterProfileId: 'tp-national',
    transporterName: 'National Roadlines', transporterType: TransporterType.fleet,
    vehicleCategoryId: 'veh-14ft-open', registrationNumber: 'GJ 01 LM 9087',
    vehicleModel: '14 ft LCV, open', driverName: 'Harpreet Singh',
    rating: 4.4, tripsCompleted: 2015, isVerified: true, documentsValid: true,
    isVehicleApproved: true, isOnline: true, serviceCities: _allCities, minutesAway: 40,
  ),
  const TransporterListing(
    id: 'lst-07', transporterProfileId: 'tp-national',
    transporterName: 'National Roadlines', transporterType: TransporterType.fleet,
    vehicleCategoryId: 'veh-19ft-closed', registrationNumber: 'GJ 01 NP 4410',
    vehicleModel: '19 ft container', driverName: 'Abdul Rahman',
    rating: 4.4, tripsCompleted: 2015, isVerified: true, documentsValid: true,
    isVehicleApproved: true, isOnline: true, serviceCities: _allCities, minutesAway: 55,
  ),
  const TransporterListing(
    id: 'lst-08', transporterProfileId: 'tp-deccan',
    transporterName: 'Deccan Freight Carriers', transporterType: TransporterType.fleet,
    vehicleCategoryId: 'veh-22ft-open', registrationNumber: 'TS 09 QR 6612',
    vehicleModel: '22 ft open truck', driverName: 'Srinivas Rao',
    rating: 4.3, tripsCompleted: 870, isVerified: true, documentsValid: true,
    isVehicleApproved: true, isOnline: true, serviceCities: _allCities, minutesAway: 60,
  ),
  const TransporterListing(
    id: 'lst-09', transporterProfileId: 'tp-deccan',
    transporterName: 'Deccan Freight Carriers', transporterType: TransporterType.fleet,
    vehicleCategoryId: 'veh-32ft-closed', registrationNumber: 'TS 09 ST 3344',
    vehicleModel: '32 ft MXL container', driverName: 'Mohammed Irfan',
    rating: 4.3, tripsCompleted: 870, isVerified: true, documentsValid: true,
    isVehicleApproved: true, isOnline: true, serviceCities: _allCities, minutesAway: 75,
  ),
  const TransporterListing(
    id: 'lst-10', transporterProfileId: 'tp-heavy',
    transporterName: 'Bharat Heavy Haulage', transporterType: TransporterType.fleet,
    vehicleCategoryId: 'veh-flatbed-40ft', registrationNumber: 'DL 01 UV 8800',
    vehicleModel: '40 ft flatbed trailer', driverName: 'Gurmeet Singh',
    rating: 4.7, tripsCompleted: 420, isVerified: true, documentsValid: true,
    isVehicleApproved: true, isOnline: true, serviceCities: _allCities, minutesAway: 90,
  ),
  const TransporterListing(
    id: 'lst-11', transporterProfileId: 'tp-anand',
    transporterName: 'Anand Tempo Service', transporterType: TransporterType.individual,
    vehicleCategoryId: 'veh-mini-closed', registrationNumber: 'MH 04 WX 1199',
    vehicleModel: 'Mini truck, box body', driverName: 'Anand More',
    rating: 4.2, tripsCompleted: 150, isVerified: true, documentsValid: true,
    isVehicleApproved: true, isOnline: true, serviceCities: ['Mumbai', 'Pune'], minutesAway: 25,
    unavailableWeekdays: [7], // Does not work on Sundays
  ),

  // ── These must be FILTERED OUT (they prove the rules work) ──────────────
  const TransporterListing(
    id: 'lst-x1', transporterProfileId: 'tp-unverified',
    transporterName: 'New Joiner Transport (KYC pending)', transporterType: TransporterType.individual,
    vehicleCategoryId: 'veh-mini-closed', registrationNumber: 'MH 01 AA 0001',
    vehicleModel: 'Mini truck', driverName: 'Pending',
    rating: 0, tripsCompleted: 0, isVerified: false, documentsValid: true,
    isVehicleApproved: false, isOnline: true, serviceCities: _allCities, minutesAway: 5,
  ),
  const TransporterListing(
    id: 'lst-x2', transporterProfileId: 'tp-expired',
    transporterName: 'Expired Insurance Carriers', transporterType: TransporterType.fleet,
    vehicleCategoryId: 'veh-14ft-closed', registrationNumber: 'MH 01 BB 0002',
    vehicleModel: '14 ft LCV', driverName: 'Expired',
    rating: 4.9, tripsCompleted: 999, isVerified: true, documentsValid: false,
    isVehicleApproved: true, isOnline: true, serviceCities: _allCities, minutesAway: 5,
  ),
  const TransporterListing(
    id: 'lst-x3', transporterProfileId: 'tp-offline',
    transporterName: 'Offline Movers', transporterType: TransporterType.individual,
    vehicleCategoryId: 'veh-pickup', registrationNumber: 'MH 01 CC 0003',
    vehicleModel: 'Pickup', driverName: 'Offline',
    rating: 4.9, tripsCompleted: 999, isVerified: true, documentsValid: true,
    isVehicleApproved: true, isOnline: false, serviceCities: _allCities, minutesAway: 5,
  ),
];

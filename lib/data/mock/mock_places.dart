// ┌──────────────────────────────────────────────────────────────────────┐
// │ MOCK DATA — Phase 1 only.                                            │
// │ A fixed list of sample locations stands in for Google Places search. │
// │ Coordinates are approximate area centres. Phase 2 replaces this with │
// │ the Google Places Autocomplete API (called through our backend so    │
// │ the API key is never stored in the app).                             │
// └──────────────────────────────────────────────────────────────────────┘

import '../models/place.dart';

const List<Place> mockPlaces = [
  // Mumbai
  Place(id: 'p-mum-1', name: 'Andheri East', address: 'MIDC, Andheri East, Mumbai, Maharashtra', city: 'Mumbai', lat: 19.1136, lng: 72.8697),
  Place(id: 'p-mum-2', name: 'Bhiwandi Warehousing Zone', address: 'Bhiwandi, Thane District, Maharashtra', city: 'Mumbai', lat: 19.2813, lng: 73.0483),
  Place(id: 'p-mum-3', name: 'Navi Mumbai APMC Market', address: 'Sector 19, Vashi, Navi Mumbai, Maharashtra', city: 'Mumbai', lat: 19.0790, lng: 73.0080),
  Place(id: 'p-mum-4', name: 'Lower Parel', address: 'Lower Parel, Mumbai, Maharashtra', city: 'Mumbai', lat: 18.9953, lng: 72.8302),
  // Pune
  Place(id: 'p-pun-1', name: 'Hinjewadi Phase 1', address: 'Hinjewadi, Pune, Maharashtra', city: 'Pune', lat: 18.5913, lng: 73.7389),
  Place(id: 'p-pun-2', name: 'Chakan MIDC', address: 'Chakan Industrial Area, Pune, Maharashtra', city: 'Pune', lat: 18.7606, lng: 73.8636),
  Place(id: 'p-pun-3', name: 'Kothrud', address: 'Kothrud, Pune, Maharashtra', city: 'Pune', lat: 18.5074, lng: 73.8077),
  // Delhi NCR
  Place(id: 'p-del-1', name: 'Okhla Industrial Area', address: 'Okhla Phase II, New Delhi', city: 'Delhi', lat: 28.5355, lng: 77.2732),
  Place(id: 'p-del-2', name: 'Gurugram Sector 18', address: 'Udyog Vihar, Gurugram, Haryana', city: 'Delhi', lat: 28.4950, lng: 77.0700),
  Place(id: 'p-del-3', name: 'Noida Sector 63', address: 'Sector 63, Noida, Uttar Pradesh', city: 'Delhi', lat: 28.6280, lng: 77.3780),
  // Bengaluru
  Place(id: 'p-blr-1', name: 'Whitefield', address: 'Whitefield, Bengaluru, Karnataka', city: 'Bengaluru', lat: 12.9698, lng: 77.7500),
  Place(id: 'p-blr-2', name: 'Peenya Industrial Area', address: 'Peenya, Bengaluru, Karnataka', city: 'Bengaluru', lat: 13.0285, lng: 77.5197),
  Place(id: 'p-blr-3', name: 'Electronic City', address: 'Electronic City Phase 1, Bengaluru, Karnataka', city: 'Bengaluru', lat: 12.8452, lng: 77.6602),
  // Ahmedabad / Surat
  Place(id: 'p-amd-1', name: 'Naroda GIDC', address: 'Naroda, Ahmedabad, Gujarat', city: 'Ahmedabad', lat: 23.0700, lng: 72.6600),
  Place(id: 'p-amd-2', name: 'SG Highway', address: 'Sarkhej–Gandhinagar Highway, Ahmedabad, Gujarat', city: 'Ahmedabad', lat: 23.0300, lng: 72.5070),
  Place(id: 'p-sur-1', name: 'Sachin GIDC', address: 'Sachin, Surat, Gujarat', city: 'Surat', lat: 21.0850, lng: 72.8820),
  // Chennai / Hyderabad
  Place(id: 'p-che-1', name: 'Guindy Industrial Estate', address: 'Guindy, Chennai, Tamil Nadu', city: 'Chennai', lat: 13.0108, lng: 80.2120),
  Place(id: 'p-hyd-1', name: 'HITEC City', address: 'HITEC City, Hyderabad, Telangana', city: 'Hyderabad', lat: 17.4435, lng: 78.3772),
  Place(id: 'p-hyd-2', name: 'Patancheru Industrial Area', address: 'Patancheru, Hyderabad, Telangana', city: 'Hyderabad', lat: 17.5320, lng: 78.2640),
];

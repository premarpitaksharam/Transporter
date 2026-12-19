-- 3 of 3: STARTING CATALOGUE
-- ⚠️ SAMPLE vehicle sizes, prices, tax and places, copied from Phase 1.
-- Check every value before launch. Edit them in the dashboard's Table Editor.

insert into public.vehicle_categories (id, name, description, body_type, payload_kg, length_m, width_m, height_m, size_class, typical_use) values
  ('veh-3w', 'Three-Wheeler Cargo', 'Compact open three-wheeler for small loads within the city.', 'open', 500, 1.65, 1.45, 1.20, 0, 'Parcels, a few cartons, small appliances'),
  ('veh-mini-open', 'Mini Truck (Open)', 'Small 4-wheeler open truck, ideal for narrow city lanes.', 'open', 750, 2.20, 1.45, 1.40, 1, 'Shop stock, small furniture, cement bags'),
  ('veh-mini-closed', 'Mini Truck (Closed)', 'Small 4-wheeler with a covered box body.', 'closed', 750, 2.20, 1.40, 1.50, 1, 'Electronics, e-commerce parcels, fragile items'),
  ('veh-pickup', 'Pickup 8 ft (Open)', 'Strong 1.5 tonne pickup for heavier city loads.', 'open', 1500, 2.50, 1.60, 1.50, 2, 'Construction material, household shifting (1 BHK)'),
  ('veh-14ft-closed', 'Truck 14 ft (Closed)', 'Light commercial vehicle with a closed container body.', 'closed', 3500, 4.20, 2.00, 2.10, 3, 'Household shifting (2–3 BHK), FMCG, electronics'),
  ('veh-14ft-open', 'Truck 14 ft (Open)', 'Light commercial vehicle with open body and side walls.', 'open', 4000, 4.30, 2.00, 1.80, 3, 'Agricultural produce, building material'),
  ('veh-19ft-closed', 'Truck 19 ft (Closed)', 'Medium container truck for inter-city loads.', 'closed', 7000, 5.80, 2.30, 2.40, 4, 'Warehouse transfers, large shifting'),
  ('veh-22ft-open', 'Truck 22 ft (Open)', 'Heavy open-body truck for bulk material.', 'open', 10000, 6.70, 2.40, 2.00, 5, 'Steel, timber, bulk agricultural goods'),
  ('veh-32ft-closed', 'Container 32 ft (Closed)', 'Large multi-axle container for full truck loads.', 'closed', 15000, 9.75, 2.40, 2.60, 6, 'Full truck load, industrial goods'),
  ('veh-flatbed-40ft', 'Flatbed Trailer 40 ft', 'Trailer with a flat deck for long or heavy machinery.', 'flatbed', 25000, 12.20, 2.50, 3.00, 6, 'Machinery, pipes, structural steel');

insert into public.places (id, name, address, city, lat, lng) values
  ('p-mum-1', 'Andheri East', 'MIDC, Andheri East, Mumbai, Maharashtra', 'Mumbai', 19.1136, 72.8697),
  ('p-mum-2', 'Bhiwandi Warehousing Zone', 'Bhiwandi, Thane District, Maharashtra', 'Mumbai', 19.2813, 73.0483),
  ('p-mum-3', 'Navi Mumbai APMC Market', 'Sector 19, Vashi, Navi Mumbai, Maharashtra', 'Mumbai', 19.0790, 73.0080),
  ('p-mum-4', 'Lower Parel', 'Lower Parel, Mumbai, Maharashtra', 'Mumbai', 18.9953, 72.8302),
  ('p-pun-1', 'Hinjewadi Phase 1', 'Hinjewadi, Pune, Maharashtra', 'Pune', 18.5913, 73.7389),
  ('p-pun-2', 'Chakan MIDC', 'Chakan Industrial Area, Pune, Maharashtra', 'Pune', 18.7606, 73.8636),
  ('p-pun-3', 'Kothrud', 'Kothrud, Pune, Maharashtra', 'Pune', 18.5074, 73.8077),
  ('p-del-1', 'Okhla Industrial Area', 'Okhla Phase II, New Delhi', 'Delhi', 28.5355, 77.2732),
  ('p-del-2', 'Gurugram Sector 18', 'Udyog Vihar, Gurugram, Haryana', 'Delhi', 28.4950, 77.0700),
  ('p-del-3', 'Noida Sector 63', 'Sector 63, Noida, Uttar Pradesh', 'Delhi', 28.6280, 77.3780),
  ('p-blr-1', 'Whitefield', 'Whitefield, Bengaluru, Karnataka', 'Bengaluru', 12.9698, 77.7500),
  ('p-blr-2', 'Peenya Industrial Area', 'Peenya, Bengaluru, Karnataka', 'Bengaluru', 13.0285, 77.5197),
  ('p-blr-3', 'Electronic City', 'Electronic City Phase 1, Bengaluru, Karnataka', 'Bengaluru', 12.8452, 77.6602),
  ('p-amd-1', 'Naroda GIDC', 'Naroda, Ahmedabad, Gujarat', 'Ahmedabad', 23.0700, 72.6600),
  ('p-amd-2', 'SG Highway', 'Sarkhej–Gandhinagar Highway, Ahmedabad, Gujarat', 'Ahmedabad', 23.0300, 72.5070),
  ('p-sur-1', 'Sachin GIDC', 'Sachin, Surat, Gujarat', 'Surat', 21.0850, 72.8820),
  ('p-che-1', 'Guindy Industrial Estate', 'Guindy, Chennai, Tamil Nadu', 'Chennai', 13.0108, 80.2120),
  ('p-hyd-1', 'HITEC City', 'HITEC City, Hyderabad, Telangana', 'Hyderabad', 17.4435, 78.3772),
  ('p-hyd-2', 'Patancheru Industrial Area', 'Patancheru, Hyderabad, Telangana', 'Hyderabad', 17.5320, 78.2640);

insert into public.fare_rules (vehicle_category_id, base_fare, included_km, per_km_rate, minimum_fare, loading_charge_per_point, special_handling_charge, extra_stop_charge) values
  ('veh-3w', 250, 3, 16, 250, 150, 100, 60),
  ('veh-mini-open', 350, 3, 20, 350, 200, 150, 80),
  ('veh-mini-closed', 400, 3, 22, 400, 200, 150, 80),
  ('veh-pickup', 550, 3, 26, 550, 300, 200, 100),
  ('veh-14ft-closed', 1200, 5, 38, 1200, 600, 400, 200),
  ('veh-14ft-open', 1100, 5, 36, 1100, 600, 400, 200),
  ('veh-19ft-closed', 2200, 5, 52, 2200, 900, 600, 300),
  ('veh-22ft-open', 2800, 5, 62, 2800, 1200, 800, 400),
  ('veh-32ft-closed', 4500, 10, 78, 4500, 1800, 1200, 500),
  ('veh-flatbed-40ft', 6500, 10, 95, 6500, 2500, 2000, 700);

insert into public.platform_settings (commission_rate, tax_rate, tax_label, toll_per_km, toll_free_km)
values (0.10, 0.05, 'GST (5% – sample rate)', 2.5, 40);

-- FOR TESTING ONLY. Does what an administrator will do later: approves one
-- transporter and gives them three sample vehicles.
--
-- First register that number in the app as "Drive & earn". Then run this in
-- the Supabase SQL Editor. Change the number below if you used another one.
--
-- In test login mode a number can have several accounts (logging out and in
-- again makes a new one). This approves the NEWEST one.
do $$
declare
  v_phone text := '9123456780';
  v_id uuid;
  v_plate text;
begin
  select t.id into v_id
  from public.transporter_profiles t join public.profiles p on p.id = t.user_id
  where p.phone = v_phone
  order by p.created_at desc limit 1;
  if v_id is null then
    raise exception 'No transporter registered with %. Register in the app first.', v_phone;
  end if;

  update public.transporter_profiles set kyc_approved = true, is_online = true
  where id = v_id;

  -- Running this twice must not add the vehicles twice.
  if exists (select 1 from public.vehicles where transporter_profile_id = v_id) then
    return;
  end if;

  -- Number plates must be unique, so each transporter gets their own digits.
  v_plate := lpad((abs(hashtext(v_id::text)::bigint) % 10000)::text, 4, '0');

  insert into public.vehicles (transporter_profile_id, vehicle_category_id, registration_number,
    model, driver_name, is_approved, documents_valid_until, service_cities, approx_minutes_away)
  select v_id, x.cat, x.reg || v_plate, x.model, x.driver, true, current_date + 365,
    (select array_agg(distinct city) from public.places), x.mins
  from (values
    ('veh-mini-closed', 'MH 12 AB ', 'Mini truck, box body', 'Ramesh Patil', 18),
    ('veh-pickup', 'MH 12 EF ', '1.5 T pickup', 'Vijay Shinde', 22),
    ('veh-14ft-closed', 'MH 14 CD ', '14 ft LCV, container', 'Sunil Jadhav', 35)
  ) as x (cat, reg, model, driver, mins);
end $$;

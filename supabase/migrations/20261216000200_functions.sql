-- 2 of 3: SERVER FUNCTIONS (everything the app is allowed to do)
--
-- "security definer" means a function runs with the database owner's rights,
-- so each one must check auth.uid() (the signed-in user) by itself.
-- "raise exception" messages are shown to the user exactly as written.

-- ── Helpers ───────────────────────────────────────────────────────────────

create function private.require_user(p_role text) returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare v_id uuid := auth.uid();
begin
  if not exists (select 1 from public.profiles where id = v_id and role = p_role) then
    raise exception 'Please log in as a % to do this.', p_role;
  end if;
  return v_id;
end $$;

-- "MH 12 AB 4321" → "MH 12 •• 4321"
create function private.mask_registration(p text) returns text
language sql immutable set search_path = '' as $$
  select case when array_length(string_to_array(p, ' '), 1) >= 4
    then split_part(p, ' ', 1) || ' ' || split_part(p, ' ', 2) || ' •• ' || split_part(p, ' ', 4)
    else '•••• ' || right(p, 4) end;
$$;

-- A vehicle as the app shows it. p_reveal = false hides the full number plate
-- and the driver's name (customers see those once the trip is confirmed).
create function private.listing_json(p_vehicle_id uuid, p_reveal boolean) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'id', v.id,
    'transporter_profile_id', t.id,
    'transporter_name', coalesce(t.company_name, p.name),
    'transporter_type', t.transporter_type,
    'vehicle_category_id', v.vehicle_category_id,
    'registration_number', case when p_reveal then v.registration_number
                                else private.mask_registration(v.registration_number) end,
    'vehicle_model', v.model,
    'driver_name', case when p_reveal then v.driver_name else '' end,
    'rating', t.rating,
    'trips_completed', (select count(*) from public.bookings b
                        where b.transporter_profile_id = t.id and b.status = 'delivered'),
    'is_verified', t.kyc_approved,
    'documents_valid', coalesce(
      v.documents_valid_until >= (now() at time zone 'Asia/Kolkata')::date, false),
    'is_vehicle_approved', v.is_approved,
    'is_online', t.is_online,
    'service_cities', to_jsonb(v.service_cities),
    'minutes_away', v.approx_minutes_away,
    'unavailable_weekdays', to_jsonb(v.unavailable_weekdays))
  from public.vehicles v
  join public.transporter_profiles t on t.id = v.transporter_profile_id
  join public.profiles p on p.id = t.user_id
  where v.id = p_vehicle_id;
$$;

-- THE matching rules. Used both to list vehicles and again when booking.
create function private.eligible_vehicles(
  p_category text, p_from_city text, p_to_city text, p_date date
) returns setof public.vehicles
language sql stable security definer set search_path = '' as $$
  select v.*
  from public.vehicles v
  join public.transporter_profiles t on t.id = v.transporter_profile_id
  where v.vehicle_category_id = p_category
    and t.kyc_approved
    and t.is_online
    and v.is_approved
    and v.documents_valid_until >= p_date  -- still valid on the trip day
    and p_from_city = any (v.service_cities)
    and p_to_city = any (v.service_cities)
    and not (extract(isodow from p_date)::int = any (v.unavailable_weekdays))
    and not exists (
      select 1 from public.bookings b
      where b.vehicle_id = v.id and b.pickup_date = p_date
        and b.status not in ('delivered', 'cancelled', 'rejectedByTransporter'));
$$;

create function private.quote_json(q public.fare_quotes) returns jsonb
language sql immutable set search_path = '' as $$
  select jsonb_build_object(
    'quote_id', q.id, 'vehicle_category_id', q.vehicle_category_id,
    'distance_km', q.distance_km, 'lines', q.lines, 'subtotal', q.subtotal,
    'tax_label', q.tax_label, 'tax', q.tax, 'total', q.total,
    'transporter_payout', q.transporter_payout, 'calculated_at', q.created_at,
    'is_distance_estimated', true);
$$;

create function private.booking_json(p_booking_id uuid, p_viewer uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'id', b.id, 'booking_number', b.booking_number,
    'customer_id', b.customer_id,
    'customer_name', coalesce(cp.business_name, c.name),
    -- Transporters do not get the number; masked calling comes in Phase 3.
    'customer_phone', case when b.customer_id = p_viewer then c.phone else '' end,
    'items', q.items, 'pickup', q.pickup, 'destination', q.destination, 'stops', q.stops,
    'pickup_date', b.pickup_date,
    'pickup_hour', extract(hour from b.pickup_time)::int,
    'pickup_minute', extract(minute from b.pickup_time)::int,
    'needs_loading_help', q.needs_loading_help,
    'needs_unloading_help', q.needs_unloading_help,
    'vehicle_category', to_jsonb(vc),
    'listing', private.listing_json(b.vehicle_id,
      b.customer_id <> p_viewer
      or b.status not in ('requested', 'assigned', 'rejectedByTransporter', 'cancelled')),
    'fare', private.quote_json(q),
    'payment_method', b.payment_method,
    'created_at', b.created_at,
    'history', (select jsonb_agg(jsonb_build_object(
        'status', e.status, 'at', e.created_at, 'by', e.by_whom, 'note', e.note) order by e.id)
      from public.booking_events e where e.booking_id = b.id),
    'photos', coalesce((select jsonb_agg(jsonb_build_object(
        'kind', ph.kind, 'path', ph.path) order by ph.id)
      from public.booking_photos ph where ph.booking_id = b.id), '[]'::jsonb))
  from public.bookings b
  join public.fare_quotes q on q.id = b.quote_id
  join public.vehicle_categories vc on vc.id = q.vehicle_category_id
  join public.profiles c on c.id = b.customer_id
  left join public.customer_profiles cp on cp.user_id = c.id
  where b.id = p_booking_id;
$$;

-- Changes the status and writes the history entry together.
create function private.set_status(
  p_booking_id uuid, p_status text, p_by text, p_note text default null
) returns void
language sql security definer set search_path = '' as $$
  update public.bookings set status = p_status, updated_at = now() where id = p_booking_id;
  insert into public.booking_events (booking_id, status, by_whom, note)
  values (p_booking_id, p_status, p_by, left(p_note, 500));
$$;

-- Finds and locks a booking that belongs to the signed-in transporter.
create function private.lock_transporter_booking(p_booking_id uuid) returns public.bookings
language plpgsql security definer set search_path = '' as $$
declare b public.bookings;
begin
  select * into b from public.bookings where id = p_booking_id for update;
  if b.id is null or not private.owns_transporter(b.transporter_profile_id) then
    raise exception 'Booking not found.';
  end if;
  return b;
end $$;

-- ── Account ───────────────────────────────────────────────────────────────

-- The signed-in user's profile, or null if they have not registered yet.
create function public.my_profile() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'id', p.id, 'phone', p.phone, 'name', p.name, 'email', p.email, 'role', p.role,
    'customer_type', c.customer_type, 'business_name', c.business_name, 'gstin', c.gstin,
    'transporter_type', t.transporter_type, 'company_name', t.company_name,
    'pan', t.pan, 'city', t.city, 'transporter_profile_id', t.id)
  from public.profiles p
  left join public.customer_profiles c on c.user_id = p.id
  left join public.transporter_profiles t on t.user_id = p.id
  where p.id = (select auth.uid());
$$;

create function public.register_profile(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_id uuid := auth.uid();
  v_phone text;
begin
  -- The phone comes from the verified login, never from the app.
  select right(phone, 10) into v_phone from auth.users
  where id = v_id and phone_confirmed_at is not null;
  if v_phone is null then
    raise exception 'Please verify your mobile number first.';
  end if;
  if exists (select 1 from public.profiles where id = v_id) then
    raise exception 'This number is already registered. Please log in.';
  end if;

  insert into public.profiles (id, phone, name, email, role)
  values (v_id, v_phone, trim(p ->> 'name'), nullif(trim(p ->> 'email'), ''), p ->> 'role');

  if p ->> 'role' = 'customer' then
    insert into public.customer_profiles (user_id, customer_type, business_name, gstin)
    values (v_id, p ->> 'customer_type', p ->> 'business_name', upper(p ->> 'gstin'));
  else
    -- kyc_approved and is_online stay false until an admin approves.
    insert into public.transporter_profiles (user_id, transporter_type, company_name, pan, city)
    values (v_id, p ->> 'transporter_type', p ->> 'company_name', upper(p ->> 'pan'), p ->> 'city');
  end if;
  return public.my_profile();
end $$;

-- Can be called without logging in. It never says whether an account exists.
create function public.request_account_recovery(p_identifier text, p_new_phone text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if (select count(*) from public.account_recovery_requests
      where created_at > now() - interval '1 hour') >= 100 then
    raise exception 'Too many requests right now. Please try again later.';
  end if;
  insert into public.account_recovery_requests (registered_email_or_gstin, new_phone)
  values (trim(p_identifier), p_new_phone)
  on conflict do nothing;
end $$;

-- ── Transporter's own vehicles ────────────────────────────────────────────

create function public.my_vehicles() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(
    jsonb_agg(private.listing_json(v.id, true) order by v.registration_number), '[]'::jsonb)
  from public.vehicles v
  join public.transporter_profiles t on t.id = v.transporter_profile_id
  where t.user_id = (select auth.uid());
$$;

create function public.set_online(p_online boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare v_id uuid := private.require_user('transporter');
begin
  update public.transporter_profiles set is_online = p_online
  where user_id = v_id and (kyc_approved or not p_online);
  if not found then
    raise exception 'Your account must be verified before you can go online.';
  end if;
end $$;

-- ── Matching and pricing ──────────────────────────────────────────────────

create function public.find_transporters(
  p_category text, p_pickup_place text, p_destination_place text, p_date date
) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_result jsonb;
begin
  perform private.require_user('customer');
  select jsonb_agg(private.listing_json(v.id, false) order by v.approx_minutes_away)
  into v_result
  from public.places a
  cross join public.places b
  cross join lateral private.eligible_vehicles(p_category, a.city, b.city, p_date) v
  where a.id = p_pickup_place and b.id = p_destination_place;
  return coalesce(v_result, '[]'::jsonb);
end $$;

-- Rebuilds a place from the server's own data; only "details" (floor,
-- landmark) comes from the customer.
create function private.resolve_place(p jsonb) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v jsonb;
begin
  select to_jsonb(pl) || jsonb_build_object('details', left(coalesce(p ->> 'details', ''), 300))
  into v from public.places pl where pl.id = p ->> 'id';
  if v is null then raise exception 'Please choose a location from the list.'; end if;
  return v;
end $$;

-- Straight-line distance × 1.3. An ESTIMATE until Google Maps is connected.
create function private.estimated_road_km(a jsonb, b jsonb) returns double precision
language sql immutable set search_path = '' as $$
  select 1.3 * 6371 * 2 * asin(least(1, sqrt(
    sin(radians((b ->> 'lat')::float8 - (a ->> 'lat')::float8) / 2) ^ 2 +
    cos(radians((a ->> 'lat')::float8)) * cos(radians((b ->> 'lat')::float8)) *
    sin(radians((b ->> 'lng')::float8 - (a ->> 'lng')::float8) / 2) ^ 2)));
$$;

create function public.calculate_fare(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_customer uuid := private.require_user('customer');
  v_cat public.vehicle_categories;
  v_rule public.fare_rules;
  v_set public.platform_settings;
  v_quote public.fare_quotes;
  v_route jsonb[];
  v_stops jsonb := '[]';
  v_stop jsonb;
  v_item jsonb;
  v_items jsonb := coalesce(p -> 'items', '[]');
  v_loading boolean := coalesce((p ->> 'needs_loading_help')::boolean, false);
  v_unloading boolean := coalesce((p ->> 'needs_unloading_help')::boolean, false);
  v_weight numeric := 0;
  v_special boolean := false;
  v_km numeric := 0;
  v_extra_km numeric;
  v_lines jsonb := '[]';
  v_subtotal numeric;
  v_tax numeric;
  v_n int;
begin
  select * into v_cat from public.vehicle_categories
  where id = p ->> 'vehicle_category_id' and is_active;
  select * into v_rule from public.fare_rules where vehicle_category_id = v_cat.id;
  select * into v_set from public.platform_settings;
  if v_cat.id is null or v_rule.vehicle_category_id is null or v_set.id is null then
    raise exception 'This vehicle type cannot be booked right now.';
  end if;

  -- Cargo: never trust the app alone with weight limits.
  if jsonb_typeof(v_items) <> 'array' or jsonb_array_length(v_items) not between 1 and 100 then
    raise exception 'Please add between 1 and 100 cargo items.';
  end if;
  for v_item in select * from jsonb_array_elements(v_items) loop
    if coalesce((v_item ->> 'quantity')::int, 0) <= 0
       or coalesce((v_item ->> 'weight_per_item')::numeric, 0) <= 0
       or coalesce((v_item ->> 'length')::numeric, 0) <= 0
       or coalesce((v_item ->> 'width')::numeric, 0) <= 0
       or coalesce((v_item ->> 'height')::numeric, 0) <= 0
       or coalesce(v_item ->> 'weight_unit', '') not in ('kg', 'tonne')
       or coalesce(v_item ->> 'length_unit', '') not in ('cm', 'metre', 'inch', 'feet')
       or coalesce(v_item ->> 'goods_type', '') not in ('general', 'furniture',
          'construction', 'machinery', 'agricultural', 'electronics', 'fragile',
          'perishable', 'other')
       or coalesce(length(v_item ->> 'name'), 0) not between 1 and 200 then
      raise exception 'Please check the quantity, size and weight of every item.';
    end if;
    v_weight := v_weight
      + (v_item ->> 'quantity')::int * (v_item ->> 'weight_per_item')::numeric
      * case v_item ->> 'weight_unit' when 'tonne' then 1000 else 1 end;
    if v_item ->> 'goods_type' in ('machinery', 'electronics', 'fragile') then
      v_special := true;
    end if;
    if v_item ->> 'goods_type' in ('electronics', 'fragile', 'perishable')
       and v_cat.body_type <> 'closed' then
      raise exception 'These goods need a closed vehicle.';
    end if;
  end loop;
  if v_weight > v_cat.payload_kg then
    raise exception 'The goods are too heavy for this vehicle.';
  end if;

  -- Route: pickup → stops in order → destination.
  if jsonb_array_length(coalesce(p -> 'stops', '[]')) > 10 then
    raise exception 'A trip can have at most 10 extra stops.';
  end if;
  v_route := array[private.resolve_place(p -> 'pickup')];
  for v_stop in select * from jsonb_array_elements(coalesce(p -> 'stops', '[]')) loop
    v_stop := private.resolve_place(v_stop);
    v_stops := v_stops || jsonb_build_array(v_stop);
    v_route := array_append(v_route, v_stop);
  end loop;
  v_route := array_append(v_route, private.resolve_place(p -> 'destination'));
  for i in 1 .. array_length(v_route, 1) - 1 loop
    v_km := v_km + private.estimated_road_km(v_route[i], v_route[i + 1])::numeric;
  end loop;
  v_km := round(greatest(v_km, 1), 1);

  -- Price = base fare + distance + services.
  v_lines := v_lines || jsonb_build_object(
    'label', format('Base fare (includes first %s km)', trim_scale(v_rule.included_km)),
    'amount', v_rule.base_fare);
  v_extra_km := greatest(v_km - v_rule.included_km, 0);
  if v_extra_km > 0 then
    v_lines := v_lines || jsonb_build_object(
      'label', format('Distance charge (%s km × ₹%s)',
                      round(v_extra_km, 1), trim_scale(v_rule.per_km_rate)),
      'amount', round(v_extra_km * v_rule.per_km_rate));
  end if;
  if v_loading then
    v_lines := v_lines || jsonb_build_object(
      'label', 'Loading assistance at pickup', 'amount', v_rule.loading_charge_per_point);
  end if;
  if v_unloading then
    v_lines := v_lines || jsonb_build_object(
      'label', 'Unloading assistance at destination',
      'amount', v_rule.loading_charge_per_point);
  end if;
  if v_special then
    v_lines := v_lines || jsonb_build_object(
      'label', 'Special handling (fragile / machinery / electronics)',
      'amount', v_rule.special_handling_charge);
  end if;
  v_n := jsonb_array_length(v_stops);
  if v_n > 0 then
    v_lines := v_lines || jsonb_build_object(
      'label', format('Additional stops (%s × ₹%s)', v_n, trim_scale(v_rule.extra_stop_charge)),
      'amount', v_n * v_rule.extra_stop_charge);
  end if;
  if v_km > v_set.toll_free_km then
    v_lines := v_lines || jsonb_build_object(
      'label', 'Tolls & state charges (estimated)',
      'amount', round(v_km * v_set.toll_per_km),
      'note', 'Estimate. Actual toll data arrives with Google Maps.');
  end if;

  select sum((l ->> 'amount')::numeric) into v_subtotal from jsonb_array_elements(v_lines) l;
  if v_subtotal < v_rule.minimum_fare then
    v_lines := v_lines || jsonb_build_object(
      'label', 'Minimum fare adjustment', 'amount', v_rule.minimum_fare - v_subtotal);
    v_subtotal := v_rule.minimum_fare;
  end if;
  v_tax := round(v_subtotal * v_set.tax_rate);

  insert into public.fare_quotes (
    customer_id, vehicle_category_id, pickup, destination, stops, items,
    needs_loading_help, needs_unloading_help, distance_km, lines,
    subtotal, tax_label, tax, total, transporter_payout)
  values (
    v_customer, v_cat.id, v_route[1], v_route[array_length(v_route, 1)], v_stops, v_items,
    v_loading, v_unloading, v_km, v_lines,
    v_subtotal, v_set.tax_label, v_tax, v_subtotal + v_tax,
    round(v_subtotal * (1 - v_set.commission_rate)))
  returning * into v_quote;
  return private.quote_json(v_quote);
end $$;

-- ── Bookings ──────────────────────────────────────────────────────────────

create function public.my_bookings() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(
    jsonb_agg(private.booking_json(b.id, (select auth.uid())) order by b.created_at desc),
    '[]'::jsonb)
  from (
    select id, created_at from public.bookings
    where customer_id = (select auth.uid())
       or transporter_profile_id in (
         select id from public.transporter_profiles where user_id = (select auth.uid()))
    order by created_at desc limit 200) b;
$$;

create function public.create_booking(
  p_quote_id uuid, p_vehicle_id uuid, p_pickup_date date, p_pickup_time time,
  p_payment_method text
) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_customer uuid := private.require_user('customer');
  q public.fare_quotes;
  v public.vehicles;
  b public.bookings;
begin
  -- The lock makes a double tap wait, then find the booking already made.
  select * into q from public.fare_quotes
  where id = p_quote_id and customer_id = v_customer for update;
  if q.id is null then raise exception 'Please get a new price and try again.'; end if;

  select * into b from public.bookings where quote_id = q.id;
  if b.id is not null then
    if b.vehicle_id = p_vehicle_id and b.pickup_date = p_pickup_date
       and b.pickup_time = p_pickup_time and b.status = 'assigned' then
      return private.booking_json(b.id, v_customer);
    end if;
    raise exception 'This price was already used. Please go back and get a new one.';
  end if;
  if q.expires_at < now() then
    raise exception 'This price has expired. Please go back and get a new one.';
  end if;
  if (p_pickup_date + p_pickup_time) at time zone 'Asia/Kolkata'
     < now() - interval '15 minutes' then
    raise exception 'The pickup time has passed. Please choose a later time.';
  end if;

  -- Check every rule again: things may have changed since the list was shown.
  select * into v from private.eligible_vehicles(
    q.vehicle_category_id, q.pickup ->> 'city', q.destination ->> 'city', p_pickup_date) e
  where e.id = p_vehicle_id;
  if v.id is null then
    raise exception 'Sorry, this vehicle is no longer available. Please choose another.';
  end if;

  begin
    insert into public.bookings (customer_id, transporter_profile_id, vehicle_id, quote_id,
      pickup_date, pickup_time, payment_method, status)
    values (v_customer, v.transporter_profile_id, v.id, q.id,
      p_pickup_date, p_pickup_time, p_payment_method, 'assigned')
    returning * into b;
  exception when unique_violation then
    raise exception 'Sorry, this vehicle is no longer available. Please choose another.';
  end;
  insert into public.booking_events (booking_id, status, by_whom)
  values (b.id, 'requested', 'customer'), (b.id, 'assigned', 'system');
  return private.booking_json(b.id, v_customer);
end $$;

create function public.accept_booking(p_booking_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.bookings;
begin
  b := private.lock_transporter_booking(p_booking_id);
  if b.status <> 'assigned' then
    raise exception 'This request can no longer be accepted.';
  end if;
  perform private.set_status(b.id, 'confirmed', 'transporter', 'Accepted at the fixed fare');
end $$;

create function public.reject_booking(p_booking_id uuid, p_reason text) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.bookings;
begin
  b := private.lock_transporter_booking(p_booking_id);
  if b.status <> 'assigned' then
    raise exception 'This request can no longer be declined.';
  end if;
  perform private.set_status(b.id, 'rejectedByTransporter', 'transporter', p_reason);
end $$;

create function public.cancel_booking(p_booking_id uuid, p_reason text) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.bookings;
begin
  select * into b from public.bookings
  where id = p_booking_id and customer_id = auth.uid() for update;
  if b.id is null then raise exception 'Booking not found.'; end if;
  if b.status not in ('requested', 'assigned', 'confirmed', 'approachingPickup') then
    raise exception 'This booking can no longer be cancelled.';
  end if;
  perform private.set_status(b.id, 'cancelled', 'customer', p_reason);
end $$;

-- p_from_status is the stage shown on the transporter's screen. If it is out
-- of date (double tap, or the customer cancelled), nothing is changed.
create function public.advance_trip(
  p_booking_id uuid, p_from_status text, p_photo_paths text[] default '{}'
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  b public.bookings;
  v_next text;
  v_path text;
begin
  b := private.lock_transporter_booking(p_booking_id);
  if b.status is distinct from p_from_status then
    raise exception 'This trip was already updated. Please check its current stage.';
  end if;
  v_next := case b.status
    when 'confirmed' then 'approachingPickup'
    when 'approachingPickup' then 'loaded'
    when 'loaded' then 'inTransit'
    when 'inTransit' then 'reachedDestination'
    when 'reachedDestination' then 'delivered' end;
  if v_next is null then raise exception 'This trip cannot move to a next stage.'; end if;

  if v_next in ('loaded', 'delivered') then
    if coalesce(cardinality(p_photo_paths), 0) not between 1 and 10 then
      raise exception 'Please add between 1 and 10 photos.';
    end if;
    foreach v_path in array p_photo_paths loop
      if split_part(v_path, '/', 1) <> b.id::text or not exists (
        select 1 from storage.objects
        where bucket_id = 'booking-photos' and name = v_path) then
        raise exception 'A photo was not uploaded. Please try again.';
      end if;
      insert into public.booking_photos (booking_id, kind, path)
      values (b.id, case v_next when 'loaded' then 'loading' else 'delivery' end, v_path);
    end loop;
  end if;
  perform private.set_status(b.id, v_next, 'transporter');
end $$;

-- ── Who may call what ─────────────────────────────────────────────────────

-- Helpers are for the functions above only, except the three that the
-- security policies use directly.
revoke execute on all functions in schema private from public, anon, authenticated;
grant execute on function
  private.owns_transporter(uuid), private.can_view_photo(text), private.can_upload_photo(text)
to authenticated;

revoke execute on function
  public.my_profile(), public.register_profile(jsonb),
  public.request_account_recovery(text, text), public.my_vehicles(),
  public.set_online(boolean), public.find_transporters(text, text, text, date),
  public.calculate_fare(jsonb), public.my_bookings(),
  public.create_booking(uuid, uuid, date, time, text), public.accept_booking(uuid),
  public.reject_booking(uuid, text), public.cancel_booking(uuid, text),
  public.advance_trip(uuid, text, text[])
from public, anon, authenticated;

grant execute on function
  public.my_profile(), public.register_profile(jsonb), public.my_vehicles(),
  public.set_online(boolean), public.find_transporters(text, text, text, date),
  public.calculate_fare(jsonb), public.my_bookings(),
  public.create_booking(uuid, uuid, date, time, text), public.accept_booking(uuid),
  public.reject_booking(uuid, text), public.cancel_booking(uuid, text),
  public.advance_trip(uuid, text, text[])
to authenticated;

grant execute on function public.request_account_recovery(text, text) to anon, authenticated;

-- 1 of 3: TABLES AND SECURITY RULES
--
-- How security works here:
--   * Row Level Security (RLS) is ON for every table, so nothing is readable
--     unless a policy below allows it.
--   * The app can never INSERT, UPDATE or DELETE directly. Every change goes
--     through a function in file 2, which checks the business rules first.

create schema if not exists private;  -- helpers the app cannot call by itself
revoke all on schema private from public;
grant usage on schema private to authenticated;

-- ── People ────────────────────────────────────────────────────────────────

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  phone text not null unique check (phone ~ '^[6-9][0-9]{9}$'),
  name text not null check (length(trim(name)) between 1 and 100),
  email text check (length(email) <= 200),
  role text not null check (role in ('customer', 'transporter')),
  created_at timestamptz not null default now()
);

create table public.customer_profiles (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  customer_type text not null check (customer_type in ('individual', 'business')),
  business_name text check (length(business_name) <= 200),
  gstin text check (gstin ~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$')
);

create table public.transporter_profiles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles (id) on delete cascade,
  transporter_type text not null check (transporter_type in ('individual', 'fleet')),
  company_name text check (length(company_name) <= 200),
  pan text check (pan ~ '^[A-Z]{5}[0-9]{4}[A-Z]$'),
  city text not null check (length(trim(city)) between 1 and 100),
  kyc_approved boolean not null default false,  -- changed by an admin only
  is_online boolean not null default false,
  rating numeric(2, 1) not null default 0       -- 0 = no ratings yet
);

-- ── Catalogue (maintained by the admin) ───────────────────────────────────

create table public.vehicle_categories (
  id text primary key,
  name text not null,
  description text not null,
  body_type text not null check (body_type in ('open', 'closed', 'flatbed')),
  payload_kg numeric not null check (payload_kg > 0),
  length_m numeric not null check (length_m > 0),
  width_m numeric not null check (width_m > 0),
  height_m numeric not null check (height_m > 0),
  size_class int not null check (size_class between 0 and 6),
  typical_use text not null,
  is_active boolean not null default true
);

-- Stands in for Google Places until that is connected. The server looks up
-- coordinates here, so the app cannot send a fake, shorter distance.
create table public.places (
  id text primary key,
  name text not null,
  address text not null,
  city text not null,
  lat double precision not null check (lat between -90 and 90),
  lng double precision not null check (lng between -180 and 180)
);

create table public.fare_rules (
  vehicle_category_id text primary key references public.vehicle_categories (id),
  base_fare numeric not null check (base_fare >= 0),
  included_km numeric not null check (included_km >= 0),
  per_km_rate numeric not null check (per_km_rate >= 0),
  minimum_fare numeric not null check (minimum_fare >= 0),
  loading_charge_per_point numeric not null check (loading_charge_per_point >= 0),
  special_handling_charge numeric not null check (special_handling_charge >= 0),
  extra_stop_charge numeric not null check (extra_stop_charge >= 0)
);

-- Exactly one row of platform-wide settings.
create table public.platform_settings (
  id boolean primary key default true check (id),
  commission_rate numeric not null check (commission_rate between 0 and 1),
  tax_rate numeric not null check (tax_rate between 0 and 1),
  tax_label text not null,
  toll_per_km numeric not null check (toll_per_km >= 0),
  toll_free_km numeric not null check (toll_free_km >= 0)
);

create table public.vehicles (
  id uuid primary key default gen_random_uuid(),
  transporter_profile_id uuid not null
    references public.transporter_profiles (id) on delete cascade,
  vehicle_category_id text not null references public.vehicle_categories (id),
  registration_number text not null unique,
  model text not null,
  driver_name text not null,
  is_approved boolean not null default false,        -- changed by an admin only
  documents_valid_until date,                        -- earliest RC/permit/insurance/PUC expiry
  service_cities text[] not null default '{}',
  unavailable_weekdays int[] not null default '{}',  -- 1 = Monday … 7 = Sunday
  approx_minutes_away int not null default 30        -- placeholder until live GPS (Phase 3)
);
create index on public.vehicles (transporter_profile_id);
create index on public.vehicles (vehicle_category_id);

-- ── Fares and bookings ────────────────────────────────────────────────────

-- The server's price AND the exact trip it was calculated for. A booking uses
-- both from here, so cargo or route cannot be changed after pricing.
create table public.fare_quotes (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles (id) on delete cascade,
  vehicle_category_id text not null references public.vehicle_categories (id),
  pickup jsonb not null,
  destination jsonb not null,
  stops jsonb not null,
  items jsonb not null,
  needs_loading_help boolean not null,
  needs_unloading_help boolean not null,
  distance_km numeric not null,
  lines jsonb not null,
  subtotal numeric not null,
  tax_label text not null,
  tax numeric not null,
  total numeric not null,
  transporter_payout numeric not null,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '30 minutes'
);
create index on public.fare_quotes (customer_id);

create sequence private.booking_number_seq start 100001;

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  booking_number text not null unique
    default 'TRB-' || nextval('private.booking_number_seq'),
  customer_id uuid not null references public.profiles (id),
  transporter_profile_id uuid not null references public.transporter_profiles (id),
  vehicle_id uuid not null references public.vehicles (id),
  quote_id uuid not null unique references public.fare_quotes (id),
  pickup_date date not null,
  pickup_time time not null,
  payment_method text not null check (payment_method in ('payOnDelivery')),
  status text not null check (status in (
    'requested', 'assigned', 'confirmed', 'approachingPickup', 'loaded',
    'inTransit', 'reachedDestination', 'delivered',
    'rejectedByTransporter', 'cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index on public.bookings (customer_id, created_at desc);
create index on public.bookings (transporter_profile_id, created_at desc);

-- The database itself refuses to double-book a vehicle, even if two customers
-- press "Confirm" at the same moment.
create unique index one_active_booking_per_vehicle_per_day
  on public.bookings (vehicle_id, pickup_date)
  where status not in ('delivered', 'cancelled', 'rejectedByTransporter');

create table public.booking_events (
  id bigint generated always as identity primary key,
  booking_id uuid not null references public.bookings (id) on delete cascade,
  status text not null,
  by_whom text not null check (by_whom in ('customer', 'transporter', 'system')),
  note text check (length(note) <= 500),
  created_at timestamptz not null default now()
);
create index on public.booking_events (booking_id, id);

create table public.booking_photos (
  id bigint generated always as identity primary key,
  booking_id uuid not null references public.bookings (id) on delete cascade,
  kind text not null check (kind in ('loading', 'delivery')),
  path text not null unique,
  created_at timestamptz not null default now()
);
create index on public.booking_photos (booking_id, id);

-- Read by support staff in the Supabase dashboard.
create table public.account_recovery_requests (
  id uuid primary key default gen_random_uuid(),
  registered_email_or_gstin text not null
    check (length(registered_email_or_gstin) between 3 and 200),
  new_phone text not null check (new_phone ~ '^[6-9][0-9]{9}$'),
  status text not null default 'open' check (status in ('open', 'resolved', 'refused')),
  created_at timestamptz not null default now()
);
create unique index one_open_recovery_per_phone
  on public.account_recovery_requests (new_phone) where status = 'open';

-- ── Who may read what ─────────────────────────────────────────────────────

alter table public.profiles enable row level security;
alter table public.customer_profiles enable row level security;
alter table public.transporter_profiles enable row level security;
alter table public.vehicle_categories enable row level security;
alter table public.places enable row level security;
alter table public.fare_rules enable row level security;
alter table public.platform_settings enable row level security;
alter table public.vehicles enable row level security;
alter table public.fare_quotes enable row level security;
alter table public.bookings enable row level security;
alter table public.booking_events enable row level security;
alter table public.booking_photos enable row level security;
alter table public.account_recovery_requests enable row level security;

revoke all on
  public.profiles, public.customer_profiles, public.transporter_profiles,
  public.vehicle_categories, public.places, public.fare_rules,
  public.platform_settings, public.vehicles, public.fare_quotes,
  public.bookings, public.booking_events, public.booking_photos,
  public.account_recovery_requests
from public, anon, authenticated;

-- The catalogue is public: the app loads it before login.
grant select on public.vehicle_categories, public.places to anon, authenticated;
create policy "anyone reads categories" on public.vehicle_categories
  for select to anon, authenticated using (true);
create policy "anyone reads places" on public.places
  for select to anon, authenticated using (true);

create function private.owns_transporter(p_profile_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.transporter_profiles t
    where t.id = p_profile_id and t.user_id = (select auth.uid()));
$$;

-- Realtime needs to read this table to know whom to notify. It holds only
-- IDs, dates and the status; names, cargo and prices come from my_bookings().
grant select on public.bookings to authenticated;
create policy "customer or transporter of the booking" on public.bookings
  for select to authenticated
  using (customer_id = (select auth.uid())
         or private.owns_transporter(transporter_profile_id));

-- ── Realtime ──────────────────────────────────────────────────────────────
alter publication supabase_realtime add table public.bookings;

-- ── Private photo storage: files are named <booking id>/<file name> ───────
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('booking-photos', 'booking-photos', false, 5242880,
        array['image/jpeg', 'image/png', 'image/webp', 'image/heic']);

create function private.can_view_photo(p_name text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.bookings b
    join public.transporter_profiles t on t.id = b.transporter_profile_id
    where b.id::text = split_part(p_name, '/', 1)
      and (select auth.uid()) in (b.customer_id, t.user_id));
$$;

-- Photos are only accepted at the two stages that ask for them.
create function private.can_upload_photo(p_name text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.bookings b
    join public.transporter_profiles t on t.id = b.transporter_profile_id
    where b.id::text = split_part(p_name, '/', 1)
      and t.user_id = (select auth.uid())
      and b.status in ('approachingPickup', 'reachedDestination'));
$$;

create policy "booking parties view photos" on storage.objects
  for select to authenticated
  using (bucket_id = 'booking-photos' and private.can_view_photo(name));
create policy "transporter uploads trip photos" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'booking-photos' and private.can_upload_photo(name));

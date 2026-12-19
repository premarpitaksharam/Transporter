-- 4: TEST LOGIN SUPPORT (accounts without a verified mobile number)
--
-- Running this file does NOT open anything up: test login stays OFF in the
-- database until you run supabase/dev/test_login_on.sql. Real OTP
-- registration keeps working exactly as before. No security policy changes.

begin;

-- Was the number proven with an OTP? Set by the server, never by the app.
alter table public.profiles add column phone_verified boolean not null default false;

-- Everyone who registered before today did so with a verified number.
update public.profiles p set phone_verified = true
from auth.users u where u.id = p.id and u.phone_confirmed_at is not null;

-- A VERIFIED number still belongs to one account only. Unverified test numbers
-- may repeat, because every test login after a log-out is a new account. This
-- also means a typed number can never block its real owner from registering.
alter table public.profiles drop constraint profiles_phone_key;
create unique index profiles_verified_phone_key
  on public.profiles (phone) where phone_verified;

-- The server's own switch. The app can neither read nor change this table.
alter table public.platform_settings
  add column allow_test_login boolean not null default false;

-- Same function as in file 2, except for where the phone number comes from.
create or replace function public.register_profile(p jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_id uuid := auth.uid();
  v_phone text;
  v_verified boolean;
begin
  -- Normal case: the phone comes from the verified login, never from the app.
  select right(phone, 10) into v_phone from auth.users
  where id = v_id and phone_confirmed_at is not null and not is_anonymous;
  v_verified := v_phone is not null;

  -- Test case: an anonymous user, and only while the switch is on.
  if not v_verified
     and exists (select 1 from auth.users where id = v_id and is_anonymous)
     and exists (select 1 from public.platform_settings where allow_test_login) then
    v_phone := p ->> 'test_phone';
    if v_phone is null or v_phone !~ '^[6-9][0-9]{9}$' then
      raise exception 'Enter a valid 10-digit mobile number.';
    end if;
  end if;

  if v_phone is null then
    raise exception 'Please verify your mobile number first.';
  end if;
  if exists (select 1 from public.profiles where id = v_id) then
    raise exception 'This number is already registered. Please log in.';
  end if;

  insert into public.profiles (id, phone, phone_verified, name, email, role)
  values (v_id, v_phone, v_verified, trim(p ->> 'name'),
          nullif(trim(p ->> 'email'), ''), p ->> 'role');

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

commit;

-- ⚠️ PERMANENTLY DELETES every anonymous test account, and every booking in
-- which a test account was the customer OR the transporter.
-- Accounts made with a real OTP are not deleted. Cannot be undone.
--
-- Uploaded trip photos stay in Storage → booking-photos; delete them there.
begin;

delete from public.bookings b
where b.customer_id in (select id from auth.users where is_anonymous)
   or b.transporter_profile_id in (
     select t.id from public.transporter_profiles t
     join auth.users u on u.id = t.user_id where u.is_anonymous);

-- Profiles, vehicles and price quotes are removed along with the user.
delete from auth.users where is_anonymous;

commit;

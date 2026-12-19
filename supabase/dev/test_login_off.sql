-- END OF TESTING. Switches test login off and shows what is left over.
-- Deletes nothing. Also turn off "Allow anonymous sign-ins" in the dashboard.
--
-- Test accounts that already exist keep working until they are deleted:
-- run delete_test_accounts.sql for that.
update public.platform_settings set allow_test_login = false where id;

select count(*) as test_accounts_still_present from auth.users where is_anonymous;

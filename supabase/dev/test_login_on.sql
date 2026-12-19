-- FOR TESTING ONLY. Lets people register without a verified mobile number.
-- Never run this on a project that real customers use.
-- Needs migration 20261216000400_test_login.sql.
update public.platform_settings set allow_test_login = true where id
returning allow_test_login;

# Connecting the app to Supabase

Until you finish these steps the app keeps running in demo mode.

## 1. Create the project
1. Sign in at https://supabase.com/dashboard and create a **new, empty** project.
2. Choose a region close to your users, for example Mumbai.
3. Save the database password somewhere safe. The app does not need it.

## 2. Install the database
Open **SQL Editor**. For each file in `supabase/migrations/`, **in this order**,
paste the whole file into a new query and press **Run** once:

1. `20261216000100_schema.sql`: tables and security rules
2. `20261216000200_functions.sql`: pricing, matching and booking rules
3. `20261216000300_sample_catalog.sql`: vehicle types, places and sample prices
4. `20261216000400_test_login.sql`: support for test login (it stays off until step 3)

If a file shows an error, stop and fix that before running the next one.

## 3. Choose how people log in

### 3a. Test login without OTP (temporary, for testing)
1. **Authentication → Sign In / Providers**: turn on **Allow anonymous sign-ins**
   and keep **Allow new users to sign up** on.
2. Keep **CAPTCHA protection** off while testing; the app does not send a CAPTCHA.
3. In the SQL Editor run `supabase/dev/test_login_on.sql`.
4. In `config/supabase.json` (step 4) keep `"TEST_LOGIN": true`.

The login screen then shows "TEST MODE – OTP DISABLED". Good to know:
- The typed number is saved with `profiles.phone_verified = false`.
- Closing the app keeps you logged in. **Logging out, or uninstalling the app,
  loses that test account for good**; the next login makes a new one.
- Several test accounts may use the same number.
- Only debug and profile builds can do this. Release builds always ask for an OTP.

**Going back to real OTP:** set `"TEST_LOGIN": false`, run
`supabase/dev/test_login_off.sql`, turn off **Allow anonymous sign-ins**, and do
step 3b. `supabase/dev/delete_test_accounts.sql` permanently deletes the test
accounts and their bookings.

### 3b. Real mobile-number login (free test numbers first)
1. Go to **Authentication → Sign In / Providers → Phone** and enable it.
2. Supabase asks for an SMS provider even for test numbers. Until you have a
   real provider, placeholder values should be enough, because nothing is sent to
   test numbers.
3. In **Test Phone Numbers and OTPs** enter:
   `919876543210=123456,919123456780=123456`
4. Choose an expiry date for the test numbers and save.

⚠️ Anyone who knows a test number and its OTP can log in as that user. Remove
the test numbers before real customers use the app.

**Real SMS later:** SMS to Indian numbers needs a paid provider and DLT
registration of your sender name and message template.

## 4. Tell the app where your project is
1. Copy `config/supabase.example.json` to `config/supabase.json`.
2. Fill in the **Project URL** and the **publishable key** from the project's
   API settings. Never use the *secret* / *service_role* key in the app.

## 5. Run it
```
flutter run --dart-define-from-file=config/supabase.json
flutter build apk --debug --dart-define-from-file=config/supabase.json     # test login works
flutter build apk --release --dart-define-from-file=config/supabase.json   # always real OTP
```
Leave out `--dart-define-from-file` to get demo mode.

## 6. Try a booking on two phones
1. Phone A: choose *Drive & earn*, log in with 91234 56780 and register.
   It shows "Verification pending", as it should.
2. In the SQL Editor, run `supabase/dev/approve_test_transporter.sql`. It approves
   that account and adds three vehicles. Close and reopen the app on phone A.
3. Phone B: choose *Book transport*, log in with 98765 43210 and register.
4. Book fragile or electronic goods between two places, for **tomorrow**.
5. The request should appear on phone A by itself. Accept it and move the trip
   along; phone B's timeline should follow.

## Where the administrator works for now
There is no admin screen yet. Use **Table Editor** in the dashboard:

| To do | Table and column |
|---|---|
| Approve a transporter | `transporter_profiles.kyc_approved` |
| Approve a vehicle, set document expiry | `vehicles.is_approved`, `documents_valid_until` |
| Change prices | `fare_rules` |
| Change commission and tax | `platform_settings` |
| See account recovery requests | `account_recovery_requests` |

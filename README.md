# Transporter — On-demand goods transport booking (Phase 2 in progress)

One Flutter codebase for **Android and iOS**. Customers book a verified goods
vehicle at a fixed, platform-calculated price; transporters accept trips
without negotiation.

> **Two modes.** *Demo mode* (the default) runs on one phone with sample data,
> labelled "Demo mode" in the app. *Supabase mode* uses a real database, login
> and live updates between phones. To connect it, follow
> [supabase/README.md](supabase/README.md).

---

## 1. How to run

### One-time setup
1. Install Flutter (this project uses Flutter 3.50 / Dart 3.14) and check it with `flutter doctor`.
2. In this folder, run `flutter pub get`.

### Android emulator (Windows, macOS or Linux)
1. Open **Android Studio → Device Manager → Create device** (for example a Pixel 8 on API 35), then start it.
2. Run `flutter devices` to check that the emulator is listed.
3. Run `flutter run` (pick the emulator if more than one device is listed).

If `flutter doctor` says *"Some Android licenses not accepted"*, run
`flutter doctor --android-licenses` and accept them.

### iOS simulator (needs a Mac with Xcode)
iOS apps can only be built on macOS. Copy or clone this project onto a Mac, then:
1. Install Xcode from the App Store, and CocoaPods (`sudo gem install cocoapods`).
2. `open -a Simulator` (or Xcode → Open Developer Tool → Simulator).
3. `flutter pub get`, then `flutter run`.

The iOS simulator has **no camera**. To test photos there, use *Choose from gallery*.

### Demo accounts
| Role | Mobile | OTP |
|---|---|---|
| Customer | 98765 43210 | 123456 |
| Transporter (fleet owner with 3 vehicles) | 91234 56780 | 123456 |

On the login screen, tap **Demo customer** or **Demo transporter** to fill these
in. Any other valid mobile number takes you to registration.

**Try the whole flow:** log in as the customer → book a *Mini Truck (Closed)*
(for example by adding a fragile or electronics item) between two Pune locations →
choose **Shree Ganesh Logistics** → confirm. Log out (Profile → Log out),
log in as the transporter → accept the request → move the trip through
each stage. Log back in as the customer to see the updated tracking timeline.
(Data lives in memory, so it resets when the app restarts.)

### Tests
`flutter test` runs 28 tests: the vehicle recommendation rules, pricing, the
transporter filtering rules, the booking life-cycle, and full UI flows on a
phone-sized screen, plus the conversion of server data and the
temporary test login.

---

## 2. Folder structure

```
lib/
├── main.dart                 Starts the app; chooses which service implementations to use
├── app.dart                  MaterialApp, theme, role-based home, logout helper
│
├── core/                     Code with no business meaning
│   ├── config/               Supabase URL and key, supplied at build time
│   ├── theme/                Colours (navy/orange) and the Material 3 theme
│   └── utils/                Rupee/date formatting, validators, GPS distance, UUIDs
│
├── data/
│   ├── models/               Plain data classes: user, cargo item, place, vehicle,
│   │                         transporter listing, fare, booking, enums
│   ├── services/             What the app needs from a backend, as interfaces
│   │                         (auth, fares, transporters, bookings) + Mock versions
│   ├── supabase/             The real versions of those services
│   └── mock/                 ⚠️ Sample data: vehicles, places, fare rates, transporters
│
├── domain/
│   └── vehicle_recommender.dart   The "which vehicle?" engine (pure Dart, unit-tested)
│
├── state/                    Shared app state
│   ├── app_scope.dart        Gives every screen access to the services
│   ├── session_controller.dart  Who is logged in
│   └── booking_draft.dart    The customer's answers while booking
│
├── widgets/                  Reusable UI: cards, buttons, step header, demo notice,
│                             vehicle illustration, route summary, status timeline,
│                             fare breakdown card
│
└── features/                 One folder per area, one file per screen
    ├── auth/                 Splash, onboarding, login, OTP, register, recover, legal
    ├── customer/
    │   ├── home/             Bottom-nav shell, home dashboard, location picker
    │   ├── booking/          Steps 1–6 of booking + success screen
    │   ├── tracking/         Tracking timeline, My Bookings
    │   └── profile/          Profile & history
    └── transporter/          Shell, dashboard, request details, trip management,
                              trips, earnings, account & vehicles
test/                         Unit and widget tests
config/                       Your Supabase settings (supabase.json is not committed)
supabase/                     Database files and the setup guide
```

### Key design decisions
* **Services behind interfaces.** Screens only talk to `AuthService`,
  `FareService`, `TransporterService`, `BookingService` and `CatalogService`.
  Each has a `Mock…` and a `Supabase…` version, and `main.dart` picks one set.
* **Pricing never happens in a screen.** Screens display whatever
  `FareService.quote()` returns. The mock calculates on the phone; the
  real one is the database function `calculate_fare`.
* **Business rules live in database functions**, not Edge Functions. Checking
  availability and saving the booking then happen in one transaction, and
  setup needs no extra tools. Edge Functions come in with Google Maps, which
  needs a secret API key.
* **Vehicle recommendation is pure Dart** in `lib/domain/`, so it is easy to
  test, and the same rules can also be enforced on the server.
* **No state-management package.** Flutter's built-in `ChangeNotifier`,
  `ListenableBuilder` and `InheritedWidget` are enough for Phase 1 and are
  easier to learn. Extra packages: `image_picker` and `supabase_flutter`.
* **Business rules are real, data is fake.** Filtering of unverified/offline
  transporters, no double-booking, allowed status changes, the history log
  and cancellation limits are all enforced in the service layer and tested.

---

## 3. Screen flow

```
Splash → Onboarding (3 pages) → Login (choose: Book transport / Drive & earn)
                                   │            └─ Recover account
                                   ▼
                                OTP ──(new number)──► Register (Individual/Business
                                   │                   or Owner/Fleet) ─┐
                    ┌──────────────┴───────────────┐                    │
                    ▼                              ▼                    │
          CUSTOMER (bottom nav)            TRANSPORTER (bottom nav) ◄───┘
          Home | My Bookings | Profile     Dashboard | Trips | Earnings | Account

Customer booking flow (from Home: pickup, drop, date, time → "Book Transport"):
  1 Cargo details (add/edit many items, photos, loading/unloading help)
  2 Route & schedule (address details, extra stops, estimated distance)
  3 Vehicle recommendation (best match + reason, larger options, "why not smaller?")
  4 Available transporters (verified only, fixed fare, pickup ETA)
  5 Fare breakdown
  6 Review & confirm (payment method, terms) → Booking placed → Tracking

Transporter flow:
  Dashboard (online switch, requests) → Request details → Accept / Decline
  → Trip: Start to pickup → Goods loaded (photos) → Start transport
          → Reached destination → Complete delivery (proof photo)
```

Booking stages (shared by customer and transporter screens):
Booking requested → Transporter assigned → Transporter confirmed → Vehicle
approaching pickup → Goods loaded → In transit → Reached destination →
Delivery completed (or Declined / Cancelled).

---

## 4. What is real and what is not

| Feature | Demo mode | Supabase mode |
|---|---|---|
| Login with OTP | ⚠️ Always 123456 | ✅ Real, or ⚠️ temporary test login without OTP (`TEST_LOGIN`, never in release builds) |
| Staying logged in | ❌ | ✅ |
| Fare calculation | ⚠️ On the phone | ✅ On the server, ⚠️ still sample rates |
| Transporters and vehicles | ⚠️ Fictional | ✅ From the database, approved by you in the dashboard |
| No double-booking | ✅ One phone | ✅ Enforced by the database |
| Booking status on the other phone | ❌ | ✅ Live while the app is open |
| Loading and delivery photos | ⚠️ On the phone | ✅ Private storage, and mandatory |
| Account recovery | ⚠️ Nothing sent | ✅ Saved for support staff to handle by hand |

In both modes:

| Feature | Status |
|---|---|
| Vehicle recommendation | ✅ Real logic, ⚠️ sample vehicle dimensions |
| Location search | ⚠️ 19 sample places (Google Places later) |
| Distance and tolls | ⚠️ Estimate: straight line × 1.3 |
| "Minutes away" | ⚠️ A fixed number per vehicle until GPS (Phase 3) |
| Photos of the customer's goods | ⚠️ Stay on the customer's phone |
| GST rate | ⚠️ Sample 5%. Must be confirmed with a CA |
| Legal documents | ⚠️ Placeholders. A lawyer must write them |
| Vehicle, driver, KYC and bank registration in the app | ❌ Next part of Phase 2 |
| Live GPS map, masked calls, online payment, invoices, ratings, push notifications, admin dashboard | ❌ Phase 3 |

---

## 5. Next steps in Phase 2
1. Transporters add vehicles, drivers and KYC documents in the app.
2. Google Places search and real road distance, called from an Edge Function.
3. A real SMS provider for OTPs.
4. Upload photos of the customer's goods.

# TailorPro

Smart Tailoring Management and AI Assistant System – final year project.
Offline-first Android app (Flutter) for an individual tailor: customers, measurements, orders, payments (khata),
dashboard, reminders, encrypted local database, automatic cloud backup and an offline Urdu / Roman Urdu / English assistant.

## Status (iterative plan, 19 steps)

| # | Step | Status |
|---|---|---|
| 1 | Requirement analysis | done |
| 2 | System design | done |
| 3 | Feasibility spikes | done |
| 4 | **UI development** (screens with demo data, premium emerald-and-gold design) | built; phone test in progress |
| 5 | AI dataset (3,851 sentences + gold set) | done |
| 6 | **Security module**: account sign-up, PIN lock, SQLCipher-encrypted database | built; phone test pending |
| 7–19 | Modules, AI, backup, testing, final APK | planned |

## What is new in this build (Day 6)
Real security: email + password account (Firebase, REST API), your own PIN (PBKDF2-SHA256, 150,000 rounds) with
persisted lockout (5 wrong -> 30 s, doubling, max 1 h), a random 256-bit database key in the Android Keystore, an
SQLCipher-encrypted database created from `assets/db/schema.sql`, auto-lock, change PIN, forgot-PIN via account
password, sign out and erase. Customers, orders and payments still show demo data until Days 7-10.
Build setting: add the repository secret `FIREBASE_API_KEY`. Firestore rules: `docs/firestore.rules`.

## Interface (Day 4)
Interface only, with in-memory demo data (nothing is saved after closing the app yet):
PIN lock (demo PIN `1234`), dashboard + 14-day calendar strip, customers with Urdu/Roman search, customer detail,
measurement forms with ¼ ½ ¾ keypad and version history, orders (categories, items, totals, status flow, cancel with
refund/credit), payments with receipt preview, assistant screen (demo keyword engine, confirmation card), settings,
English / Urdu with right-to-left layout.

## Install on a phone
Every push builds an APK with GitHub Actions. On `main` it is attached to a release (see **Releases**).
Download `tailorpro-demo.apk` on the phone and install it (allow "install unknown apps" for the browser once).
Branch builds upload the APK as a workflow artifact instead.

Build logs are written to the `ci-logs` branch after every run.

## Build locally
```
flutter create --platforms=android --org com.tailorpro --project-name tailorpro .   # generates android/ once
flutter pub get
flutter test
flutter run            # or: flutter build apk --release
```

## Layout
```
lib/
  core/        theme, strings (English + Urdu), formatting, Roman Urdu normaliser, shared widgets, measurement keypad
  data/        models, garment templates (proposal 6.3), in-memory demo store
  state/       app settings + lock state (Provider)
  ai/          demo assistant (replaced by the trained offline model on Days 12–16)
  screens/     one file per screen
test/          unit tests (name matching, money, balances, order totals)
```
Design documents (requirements, system design, security design, database schema, feasibility report) are kept with the project documentation.

## Design and licences
Emerald-and-gold light theme (tokens in `lib/core/design.dart`, theme in `lib/core/theme.dart`).
Bundled fonts (work fully offline): **Inter** and **Crimson Pro**, both under the SIL Open Font License (see `assets/fonts/`).
Urdu text uses the phone's own Urdu font until a bundled Urdu font is added.

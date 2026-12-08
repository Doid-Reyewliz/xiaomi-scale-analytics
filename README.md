# Xiaomi Scale Analytics

Offline-first Flutter Android application for **Xiaomi / Mijia BLE scales** (including **Xiaomi Body Composition Scale S400** encrypted MiBeacon v5 `0xFE95` as well as Mi Scale 1/2 `0x181B` & `0x181D`), local BIA body composition analytics, **Android Health Connect** two-way sync, Material 3 Expressive adaptive UI, and CSV/PDF reporting.

## Features

- **BLE Scale Capture (`Live Capture` — start screen)**
  - Unencrypted Mi Scale 1 (`0x181D`) and Mi Body Composition Scale 2 (`0x181B`).
  - Encrypted **Xiaomi Scale S400 / S200** MiBeacon v5 (`0xFE95`, AES-128-CCM) with per-scale MAC & 32-hex Bindkey configuration.
  - Session deduplication, stabilization state machine, audible completion tone (`ToneGenerator`), and multi-user weight auto-matching (`±4.5 kg`, ambiguity prompt at `±1.5 kg`).
- **Compact Dashboard & Measurement History**
  - 2-column compact BIA gauge grid (BMI, Body Fat %, Muscle Mass, Water %, Visceral Fat, Bone Mass, BMR) + 8th **Today's Steps & Sleep** card from Health Connect.
  - Measurement history modal sheet with delete, profile reassignment, manual weigh-in entry, and automatic recalculation of all weekly/monthly WoW & MoM stats.
- **Analytics (`fl_chart`)**
  - Weekly (7-day) & Monthly (30-day) moving average weight trends and Body Fat % vs Muscle Mass charts.
  - Rounded interactive touch tooltips with series legend labels.
- **Android Health Connect (Native `connect-client:1.1.0`)**
  - Automatic upload of Weight, Body Fat, Lean Body Mass, Bone Mass, Body Water Mass, and BMR after weigh-ins + 30-day idempotent catch-up sync (`clientRecordId`).
  - Reads daily **Steps** (`StepsRecord`) and **Sleep** (`SleepSessionRecord`) into Export previews, Dashboard, CSV (`Steps`, `Sleep (hrs)`), and single-page A4 PDF dashboards.
- **Backup & Restore + Persisted Settings (Drift SQLite v4)**
  - Persists active profile, completion sound, weight units (`kg`/`lb`), theme (`System`/`Light`/`Dark`), and language (`Auto`/`EN`/`RU`) in `AppSettings`.
  - Atomic JSON Backup & Restore UI with an opt-in **Include scale bindkeys** toggle (excluded by default for privacy).
- **Material 3 Expressive & Android 17 Frosted Glass**
  - Live-reactive Android 12+ Material You dynamic wallpaper palette (`DynamicSchemeVariant.expressive`), Light & Dark modes, Floating Frosted-Glass Expanding-Pill Navigation Bar (adapting to `NavigationRail` on wide/landscape screens), and Google-style Frosted Glass adaptive launcher icon with monochrome themed-icon support.

## Development & Verification

```bash
# Fetch packages & generate Drift database code
flutter pub get
dart run build_runner build

# Static analysis & full test suite (133+ unit, widget, and DB tests)
flutter analyze
flutter test

# Build release Android APK
flutter build apk --release
```

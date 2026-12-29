<p align="center">
  <img src="assets/icon/app_icon_1024.png" alt="Xiaomi Scale Analytics Logo" width="112" style="border-radius: 26px;" />
</p>

<h1 align="center">Xiaomi Scale Analytics</h1>

<p align="center">
  Offline-first Flutter Android application for <strong>Xiaomi / Mijia BLE scales</strong> (including <strong>Xiaomi Body Composition Scale S400 / S200</strong> encrypted MiBeacon v5 <code>0xFE95</code> and Mi Scale 1/2 <code>0x181B</code> / <code>0x181D</code>), 7-metric BIA body composition analytics, native <strong>Android Health Connect</strong> sync, and a <strong>Material 3 Expressive</strong> UI driven by live system Material You colors.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Material%203-Expressive-36618E" alt="Material 3 Expressive" />
  <img src="https://img.shields.io/badge/Android-API%2026%E2%80%9337-3DDC84?logo=android&logoColor=white" alt="Android" />
  <img src="https://img.shields.io/badge/SQLite-Drift%20v5-193A5C" alt="Drift v5" />
  <img src="https://img.shields.io/badge/License-MIT-blue" alt="MIT License" />
</p>

---

## Screenshots

Captured on **Pixel 10 Pro** with native Android Material You dynamic wallpaper colors, offline rounded `Google Sans Flex`, and bespoke custom vector icons.

| Live Capture | Dashboard | Analytics | Export |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/live_capture.png" alt="Live Capture screen" width="210" /> | <img src="docs/screenshots/dashboard.png" alt="Dashboard screen" width="210" /> | <img src="docs/screenshots/analytics.png" alt="Analytics screen" width="210" /> | <img src="docs/screenshots/export.png" alt="Export screen" width="210" /> |

---

## Features

- **BLE Scale Capture (`Live Capture` — start screen)**
  - Supports unencrypted Mi Scale 1 (`0x181D`) & Mi Body Composition Scale 2 (`0x181B`), plus encrypted **Xiaomi Scale S400 / S200** MiBeacon v5 (`0xFE95`, AES-128-CCM) with per-scale MAC & 32-hex Bindkey setup.
  - Real-time stabilization state machine, impedance progress tracking, target weight spectrum ruler, native `AudioTrack` two-tone completion chime, and multi-user weight auto-matching (`±4.5 kg`, ambiguity picker at `±1.5 kg`).
- **Dashboard & Body Composition**
  - Full-bleed atmospheric weight hero with 7-day delta pill, goal progress spectrum, and expandable proportional stage bars (Body Fat %, Muscle Mass, Water %, Bone Mass) with `[Optimal]` target brackets.
  - 2×2 Key Vitals grid (BMI, Visceral Fat, BMR, and Today's Steps & Sleep from Health Connect) plus a measurement history modal sheet with delete, profile reassignment, manual weigh-in entry, and automatic stats recalculation.
- **Analytics (`fl_chart`)**
  - Weekly (7-day) & Monthly (30-day) moving-average weight curves and dual Body Fat % vs Muscle Mass charts.
  - Interactive touch scrubbing paired with an accessible point-inspector stepper (`<` / `>`) and 2×2 Bento KPI summaries.
- **Export, Android Health Connect & JSON Backup**
  - Symmetric 2×2 report preview and action grids for **CSV**, single-page A4 **PDF**, **Share**, and **Save to Files**.
  - Native **Health Connect (`connect-client:1.1.0`)** upload of Weight, Body Fat, Lean Body Mass, Bone Mass, Body Water Mass, and BMR (idempotent `clientRecordId` 30-day sync) plus daily Steps & Sleep import.
  - Atomic JSON Backup & Restore with an opt-in **Include scale bindkeys** toggle (excluded by default for privacy).
- **Multi-User Profiles & Custom Avatars (Drift SQLite v5)**
  - Upload, change, or remove a local profile photo via Android's native `PickVisualMedia` Photo Picker (no storage permissions required, automatic EXIF rotation, centered `512×512` JPEG crop).
  - Persists active profile, avatar path, completion sound, weight units (`kg`/`lb`), theme (`System`/`Light`/`Dark`), and language (`Auto`/`EN`/`RU`).
- **Material 3 Expressive Design System**
  - Reads exact native Android 14+ `android.R.color.system_*` light/dark roles (and API 31–33 tonal swatches) directly from the device wallpaper theme — zero hardcoded semantic UI colors.
  - Offline rounded **`Google Sans Flex`** variable font (`ROND = 100`, Latin + Cyrillic, tabular numerals), 21 bespoke rounded custom vector icons (`AppIcon`), seamless 3-layer gradient dissolve headers, and a floating stadium-pill toolbar with spring-bounce transitions (`Curves.easeOutBack`, reduced-motion safe, adapting to `NavigationRail` on wide screens).
  - Full reusable design specification documented in [`DESIGN.md`](DESIGN.md).

---

## Development & Verification

```bash
# Fetch packages & generate Drift v5 database code
flutter pub get
dart run build_runner build

# Static analysis & full test suite (140 unit, widget, and DB tests)
flutter analyze
flutter test

# Build release Android APK
flutter build apk --release
```

## License

Released under the [MIT License](LICENSE).

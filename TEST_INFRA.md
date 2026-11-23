# TEST_INFRA.md — Opaque-Box E2E Test Infrastructure & Specification

**Project**: Xiaomi Scale Offline Analytics App  
**Spec Reference**: `/home/antigravity/PROJECT.md` & `/home/antigravity/.agents/teamwork/ORIGINAL_REQUEST.md`  
**Test Directory**: `/home/antigravity/integration_test/`

---

## 1. Opaque-Box Testing Principles

1. **Strict Interface Boundary**: All E2E tests interact exclusively through:
   - `PROJECT.md § Interface Contracts` (`BleScaleDataSource`, `BiometricsCalculator`, `StatsAggregator`, `MeasurementRepository`, `UserRepository`, `BackupService`, `ReportExportService`) and `lib/core/domain/entities/*`.
   - `lib/app.dart` (root Flutter widget & Riverpod `ProviderScope`).
   - `lib/core/database/app_database.dart` (solely to instantiate `AppDatabase(NativeDatabase.memory())`).
2. **Zero Internal Coupling**: `integration_test/` **never** imports `lib/features/*/data/` internals (`XiaomiScalePacketParser`, `XiaomiBiaCalculator`, `DartStatsAggregator`, `CsvExporter`, `PdfDashboardGenerator`, `MockBleDataSource`, `ScaleSessionManager`).
3. **Genuine Verification**: Every test asserts on observable UI state (`WidgetTester` finders, text, gauges, `fl_chart` widgets, navigation), persisted repository state (`MeasurementRepository`, `UserRepository`), or generated artifacts on disk (`.csv` UTF-8 BOM + locale rows, `.pdf` `%PDF-` header + non-empty bytes, `.json` backup structure).

---

## 2. Test Harness & Helper Architecture (`/home/antigravity/integration_test/helpers/`)

| File | Responsibility |
|---|---|
| `fake_ble_scale_data_source.dart` | Implements `BleScaleDataSource` (`connectionState`, `readings`, `startScan()`, `stopScan()`, `dispose()`). Backed by broadcast `StreamController`s. Exposes test-only emitters (`emitConnectionState`, `emitReading`, `emitWeighingSequence`, `emitError`) and lifecycle counters (`scanStartCount`, `scanStopCount`, `isDisposed`). |
| `test_app_harness.dart` | Boots `ProviderScope` with `AppDatabase(NativeDatabase.memory())`, `FakeBleScaleDataSource`, isolated `Directory.systemTemp` for CSV/PDF/JSON artifacts, and `TestDefaultBinaryMessengerBinding` stubs at the OS platform-channel boundary (`share_plus`, `path_provider`). Registers `addTearDown` cleanup. |
| `seed_fixtures.dart` | Deterministic builders for `UserProfile` (adult male/female, youth, senior, extreme bounds), `BleScaleReading` (Mi Smart Scale 1/2 `0x181D` weight-only, Mi Body Composition Scale 1/2 `0x181B` with impedance, `0xFFFD` missing impedance, `kg`/`lbs`/`jin`, `weightRemoved`, invalid timestamps), and 7d/30d history series with realistic water fluctuations. |
| `pump_utils.dart` | Bounded `pumpAndSettle` helpers, `go_router` screen navigation helpers (`goToLiveCapture`, `goToDashboard`, `goToAnalytics`, `goToExport`, `goToProfile`), and semantic/key/text finders. |

---

## 3. Feature-to-Test Matrix (All 15 Features: Tier 1 & Tier 2)

Every feature in `PROJECT.md § Feature Inventory` is mapped to **>=5 Tier 1 (Happy-Path)** tests and **>=5 Tier 2 (Boundary & Corner Case)** tests.

### F1: Flutter SDK & Project Scaffold
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F1-01`: App boots via `ProviderScope` + `App` root widget without uncaught exceptions.
  - `T1-F1-02`: `go_router` navigates cleanly across all 4 primary routes (Live Capture, Dashboard, Analytics, Export) and Profile.
  - `T1-F1-03`: Material 3 theme applies consistently across light/dark surfaces and typography.
  - `T1-F1-04`: Core domain entities (`UserProfile`, `RawMeasurementData`, `CalculatedMetricsData`, `BleScaleReading`) instantiate and compare by value/fields.
  - `T1-F1-05`: Riverpod `ProviderContainer` resolves all core repository and service providers cleanly.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F1-01`: Unknown/invalid `go_router` route path falls back or displays error screen without crashing.
  - `T2-F1-02`: Rapid back-and-forth navigation between all 4 screens does not throw `setState` after `dispose`.
  - `T2-F1-03`: Small/narrow viewport (`320x568`) renders all 4 screens without fatal layout overflow.
  - `T2-F1-04`: Large/tablet viewport (`1024x768`) renders all 4 screens cleanly.
  - `T2-F1-05`: Disposing `ProviderContainer` / tearing down widget tree leaves zero active timers or open stream errors.

### F2: SQLite (Drift) Schema & Migrations
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F2-01`: `AppDatabase(NativeDatabase.memory())` initializes all 5 tables (`Users`, `RawMeasurements`, `CalculatedMetrics`, `WeeklyStats`, `MonthlyStats`).
  - `T1-F2-02`: `CalculatedMetrics` stores all 7 required metrics (`bmi`, `body_fat`, `muscle_mass`, `water`, `visceral`, `bone_mass`, `bmr`).
  - `T1-F2-03`: Composite index `(user_id, timestamp)` supports ordered range queries in chronological/reverse order.
  - `T1-F2-04`: `PRAGMA foreign_keys = ON` is active on the database connection.
  - `T1-F2-05`: `WeeklyStats` and `MonthlyStats` cache tables store and retrieve aggregated period records per user.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F2-01`: Inserting `RawMeasurement` for a non-existent `user_id` is rejected by foreign key constraint.
  - `T2-F2-02`: Inserting `CalculatedMetrics` for a non-existent `measurement_id` is rejected by foreign key constraint.
  - `T2-F2-03`: `RawMeasurement.impedance` accepts `null` (weight-only scale) without constraint violation.
  - `T2-F2-04`: Deleting a `User` cascades or cleans up dependent measurements/metrics/stats according to schema rules.
  - `T2-F2-05`: Querying an empty `RawMeasurements` table or empty date range returns `[]` without SQL errors.

### F3: Repositories & ACID + JSON Backup
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F3-01`: `UserRepository.upsertUser` creates and updates `UserProfile`, verifiable via `getUser` and `watchUsers`.
  - `T1-F3-02`: `MeasurementRepository.saveMeasurement` atomically persists `RawMeasurementData`, `CalculatedMetricsData`, and optional stats.
  - `T1-F3-03`: `MeasurementRepository.watchLatest` emits reactive updates immediately upon new measurement save.
  - `T1-F3-04`: `MeasurementRepository.getInRange` returns measurements bounded inclusively by `[start, end]`.
  - `T1-F3-05`: `BackupService.exportJsonBackup` and `restoreFromJsonBackup` round-trip users, measurements, and metrics into a fresh DB.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F3-01`: Failed `saveMeasurement` transaction rolls back both `RawMeasurements` and `CalculatedMetrics` (no orphan rows).
  - `T2-F3-02`: `restoreFromJsonBackup` with malformed/corrupted JSON throws an exception and leaves existing DB rows untouched.
  - `T2-F3-03`: `restoreFromJsonBackup` with missing file throws a clean error without corrupting state.
  - `T2-F3-04`: `getInRange` with `start > end` returns an empty list `[]` safely.
  - `T2-F3-05`: `exportJsonBackup` writes atomically (no leftover `.tmp` partial files on success).

### F4: Xiaomi BLE Protocol (`0x181D`, `0x181B`)
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F4-01`: `0x181B` stabilized reading with `hasImpedance = true` in `kg` flows through capture and persists weight + impedance.
  - `T1-F4-02`: `0x181D` weight-only stabilized reading (`hasImpedance = false`, `impedance = null`) persists weight and BMI.
  - `T1-F4-03`: Reading originating in `lbs` unit is normalized to `kg` internally (`weightKg`).
  - `T1-F4-04`: Reading originating in `jin` unit is normalized to `kg` internally (`weightKg`).
  - `T1-F4-05`: Device timestamp from reading is preserved accurately in `RawMeasurementData.timestamp`.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F4-01`: `0xFFFD` / `0x0000` impedance reading (`hasImpedance = false`, `impedance = null`) is handled without `NaN` or crash.
  - `T2-F4-02`: Out-of-range impedance (`< 100` or `> 1500` Ohms, e.g., `50` or `2000`) is treated as invalid/missing (`null` or guarded).
  - `T2-F4-03`: Unset/invalid scale clock (`year = 1970` or `month = 0` / `day = 99`) falls back to current UTC time or safe validation.
  - `T2-F4-04`: Zero or negative weight reading (`<= 0.0 kg`) is rejected and never persisted to DB.
  - `T2-F4-05`: `isWeightRemoved = true` flag closes/resets session without saving a duplicate or zero-weight row.

### F5: BLE Scanner, Deduplication & Stream Lifecycle
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F5-01`: Entering Live Capture invokes `BleScaleDataSource.startScan()` and updates connection state to `scanning`.
  - `T1-F5-02`: Stream transitions `scanning -> connected -> reading` update UI reactively.
  - `T1-F5-03`: Unstabilized intermediate readings update live weight display without writing to DB.
  - `T1-F5-04`: Stabilized + impedance-completed reading triggers single persistence event.
  - `T1-F5-05`: Leaving Live Capture invokes `stopScan()` and cleans up active subscriptions.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F5-01`: Duplicate stabilized readings emitted within cooldown window are deduplicated (only 1 DB row saved).
  - `T2-F5-02`: Two identical weights separated by `isWeightRemoved = true` are treated as two distinct weigh-ins.
  - `T2-F5-03`: BLE stream `emitError` (adapter off / disconnect) surfaces error state without crashing app.
  - `T2-F5-04`: Re-entering Live Capture after disconnect restarts scan cleanly without duplicate listeners.
  - `T2-F5-05`: Disposing `BleScaleDataSource` / `ProviderContainer` while stream is active causes zero "Bad state: Cannot add new events after calling close" errors.

### F6: Biometrics BIA Calculator
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F6-01`: Computes all 7 metrics (`bmi`, `bodyFatPct`, `muscleMassKg`, `waterPct`, `visceralFat`, `boneMassKg`, `bmrKcal`) for adult male with valid impedance.
  - `T1-F6-02`: Computes all 7 metrics for adult female with valid impedance.
  - `T1-F6-03`: `BiometricsCalculator.evaluateNorm` returns `NormStatus` (low/normal/high/etc.) for each `MetricType`.
  - `T1-F6-04`: Higher impedance at same weight/height/age/gender produces higher `bodyFatPct` and lower `muscleMassKg`.
  - `T1-F6-05`: `bmrKcal` follows Mifflin-St Jeor expectation (higher weight/height -> higher BMR; male > female at equal stats).
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F6-01`: Missing impedance (`null`) computes BMI and BMR and either leaves BIA fields `null` or uses Deurenberg fallback with zero `NaN`/`Infinity`.
  - `T2-F6-02`: Extreme low/high age bounds (age `6` and age `99`) produce clamped, finite physiological values.
  - `T2-F6-03`: Extreme height bounds (`90 cm` and `220 cm`) produce clamped, finite physiological values.
  - `T2-F6-04`: Extreme weight bounds (`5 kg` and `150 kg`) clamp `visceralFat` within `[1, 50]` and `bodyFatPct` within `[5.0, 75.0]` (or `[3.0, 60.0]` fallback).
  - `T2-F6-05`: Invalid/zero height (`<= 0`) or weight (`<= 0`) is guarded against division-by-zero (`NaN`/`Infinity`).

### F7: Statistical Aggregations & Trend Smoothing
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F7-01`: `computeMovingAverage(windowDays: 7)` computes calendar-windowed 7-day SMA accurately.
  - `T1-F7-02`: `computeMovingAverage(windowDays: 30)` computes calendar-windowed 30-day SMA accurately.
  - `T1-F7-03`: `computeMedian` returns exact middle value for odd $N$ and mean of two middle values for even $N$.
  - `T1-F7-04`: `computeWeeklyStat` computes avg, min, max, count, and WoW delta vs `previousWeek`.
  - `T1-F7-05`: `computeMonthlyStat` + `computeEwmaTrend` + `generateInsights` compute MoM delta, goal %, smoothed trend, and non-empty insights.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F7-01`: Empty measurement list `[]` returns empty moving averages, `null` median, and safe zero/empty stats.
  - `T2-F7-02`: Single measurement (`N = 1`) computes valid SMA, median, and `previousWeek = null` without division by zero.
  - `T2-F7-03`: Single-day hydration spike (+2.0 kg outlier) is resisted by median and smoothed by EWMA.
  - `T2-F7-04`: Irregular weigh-in gaps (e.g., 10-day gap) use calendar windows rather than sample count.
  - `T2-F7-05`: `targetWeight == startWeight` in `computeMonthlyStat` guards against `0/0` NaN in `goalProgressPct`.

### F8: Screen 1 — Live Capture UI
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F8-01`: Live Capture screen renders scanning/waiting state and weighing animation area.
  - `T1-F8-02`: Emitting unstabilized readings updates displayed live weight (`kg`) in real time.
  - `T1-F8-03`: Emitting `isStabilized = true, hasImpedance = false` displays stabilization indicator and BIA-in-progress indicator.
  - `T1-F8-04`: Emitting `isStabilized = true, hasImpedance = true` displays completion state and auto-saves measurement.
  - `T1-F8-05`: User can navigate from Live Capture to Dashboard to view the newly saved measurement.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F8-01`: Missing active user profile prompts user to create/select profile or handles gracefully without crash.
  - `T2-F8-02`: Rapid stream of 20 unstabilized packets in 500ms renders smoothly without widget tree exceptions.
  - `T2-F8-03`: Weight-only `0x181D` stabilized reading (no impedance) still completes/saves or offers save without hanging forever on BIA indicator.
  - `T2-F8-04`: BLE error state displays retry/error banner and allows recovery.
  - `T2-F8-05`: Duplicate stabilized packet does not show duplicate save notifications or double-write DB.

### F9: Screen 2 — Dashboard UI & Profile Management
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F9-01`: Dashboard displays latest weight and all 7 calculated metrics (BMI, Body Fat %, Muscle Mass, Water %, Visceral Fat, Bone Mass, BMR).
  - `T1-F9-02`: Dashboard renders norm status gauges/indicators (`NormStatus`) for metrics.
  - `T1-F9-03`: Dashboard displays 7-day weight delta when prior-week data exists.
  - `T1-F9-04`: Profile screen creates and saves a new `UserProfile` (name, gender, birthdate, height, targetWeight).
  - `T1-F9-05`: Profile screen edits existing `UserProfile` and persists updated target weight/height.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F9-01`: Dashboard with 0 measurements displays clean empty-state prompt (no null-dereference).
  - `T2-F9-02`: Dashboard with weight-only measurement (`impedance = null`) renders weight/BMI cleanly and shows `N/A` or estimated badge for BIA metrics.
  - `T2-F9-03`: Dashboard with only 1 measurement (no 7-day history) shows `0.0` or `--` delta without crash.
  - `T2-F9-04`: Profile form rejects invalid height (`<= 0` or `> 300`), negative target weight, or empty name.
  - `T2-F9-05`: Switching active user profile immediately updates Dashboard metrics to that user's latest measurement.

### F10: Screen 3 — Weekly/Monthly Analytics UI (`fl_chart`)
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F10-01`: Analytics screen renders weight + moving average `fl_chart` (`LineChart`) with seeded data.
  - `T1-F10-02`: Analytics screen renders Fat / Muscle ratio chart.
  - `T1-F10-03`: Weekly summary card displays average weight, min, max, and WoW delta.
  - `T1-F10-04`: Monthly summary card displays 30-day dynamics and goal achievement percentage.
  - `T1-F10-05`: Toggling between Weekly (7d) and Monthly (30d) views updates charts and summaries.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F10-01`: Analytics with 0 measurements renders empty state without `fl_chart` `minX == maxX` assertion error.
  - `T2-F10-02`: Analytics with exactly 1 measurement renders chart/summary safely without `fl_chart` zero-range crash.
  - `T2-F10-03`: Analytics with identical weights across 7 days (`min == max`) renders horizontal line safely (`minY < maxY` padding).
  - `T2-F10-04`: Analytics with weight-only measurements (no BIA) renders Weight chart without crashing Fat/Muscle chart.
  - `T2-F10-05`: Large dataset (90+ days of measurements) renders within bounded frame time without overflow.

### F11: Screen 4 — Export & Reports UI
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F11-01`: Export screen renders date-range selector and Weekly/Monthly quick presets.
  - `T1-F11-02`: Selecting Weekly or Monthly preset updates the displayed report preview summary.
  - `T1-F11-03`: Triggering CSV export button invokes `ReportExportService.exportCsv` and shows success feedback.
  - `T1-F11-04`: Triggering PDF export button invokes `ReportExportService.generatePdfDashboard` and shows success feedback.
  - `T1-F11-05`: Triggering Share / Save actions invokes system share/save integration cleanly.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F11-01`: Export screen with 0 measurements in selected date range disables export or shows clear empty-range message.
  - `T2-F11-02`: Custom date range where `start == end` (single-day export) succeeds if measurement exists on that day.
  - `T2-F11-03`: Custom date range with `start > end` is prevented or normalized cleanly.
  - `T2-F11-04`: Rapid double-tap on Export PDF/CSV does not crash or corrupt output file.
  - `T2-F11-05`: Export error (e.g., unwritable path) displays error feedback without crashing UI.

### F12: CSV/Excel Export
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F12-01`: `exportCsv` creates a non-empty `.csv` file on disk.
  - `T1-F12-02`: Generated CSV starts with UTF-8 BOM (`0xEF, 0xBB, 0xBF`) for Excel compatibility.
  - `T1-F12-03`: CSV header row includes explicit column names with units (e.g., `Weight (kg)`, `Body Fat (%)`, `BMR (kcal)`).
  - `T1-F12-04`: CSV rows join `RawMeasurements` and `CalculatedMetrics` for all measurements in `[start, end]`.
  - `T1-F12-05`: `locale` parameter (`en_US` vs `ru_RU` / `de_DE`) formats date/time strings using `intl` locale conventions.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F12-01`: `exportCsv` with 0 measurements in range produces header-only valid CSV (or throws handled empty error) without crash.
  - `T2-F12-02`: Weight-only measurements (`impedance = null`, nullable BIA fields) serialize empty/blank cells cleanly without `"null"` string pollution or crash.
  - `T2-F12-03`: User names containing commas, quotes, or Cyrillic/Unicode characters are properly CSV-escaped and UTF-8 encoded.
  - `T2-F12-04`: Measurements outside `[start, end]` or belonging to another `userId` are strictly excluded.
  - `T2-F12-05`: Boundary timestamps at exact `start` and `end` are included accurately.

### F13: Single-Page PDF Dashboard Generator
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F13-01`: `generatePdfDashboard` creates a non-empty `.pdf` file starting with `%PDF-` magic bytes.
  - `T1-F13-02`: Generated PDF is a single-page A4 dashboard (`/Count 1` page object in PDF structure).
  - `T1-F13-03`: Weekly period (`ReportPeriod.weekly`) generates valid PDF dashboard with weekly summary.
  - `T1-F13-04`: Monthly period (`ReportPeriod.monthly`) generates valid PDF dashboard with 30-day summary.
  - `T1-F13-05`: Generated PDF incorporates user profile info, KPI summary, trend chart, table, and insights without layout overflow.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F13-01`: PDF generation with 0 measurements in range handles empty state cleanly without `TooManyPagesException` or division by zero.
  - `T2-F13-02`: PDF generation with 1 measurement renders single-point chart/table on 1 page without crash.
  - `T2-F13-03`: PDF generation with 60+ measurements in a month truncates/summarizes table to remain strictly 1 page (`TooManyPagesException` prevented).
  - `T2-F13-04`: Weight-only measurements (no BIA impedance) generate valid 1-page PDF without null-dereference.
  - `T2-F13-05`: Long user name or Cyrillic characters render safely without PDF font crash.

### F14: System Share / Save Integration
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F14-01`: `ReportExportService.shareFile` invokes platform share channel with the generated file path.
  - `T1-F14-02`: `ReportExportService.shareFile` passes optional `subject` metadata.
  - `T1-F14-03`: `ReportExportService.saveToFiles` persists/copies file to target destination and returns path.
  - `T1-F14-04`: Sharing a CSV file from Export UI completes end-to-end.
  - `T1-F14-05`: Sharing a PDF file from Export UI completes end-to-end.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F14-01`: `shareFile` with non-existent file throws a clear error rather than crashing silently.
  - `T2-F14-02`: User canceling `saveToFiles` dialog (`null` return) is handled gracefully in UI.
  - `T2-F14-03`: Platform share channel throwing `PlatformException` surfaces user-friendly error.
  - `T2-F14-04`: Sharing a file with spaces/Unicode in filename succeeds.
  - `T2-F14-05`: Repeated consecutive share invocations do not lock or corrupt the exported file.

### F15: E2E Test Suite & Final Polish
- **Tier 1 (Feature Coverage — 5 tests)**:
  - `T1-F15-01`: All Tier 1 core flows execute headlessly with `FakeBleScaleDataSource` and `NativeDatabase.memory()`.
  - `T1-F15-02`: All Tier 2 boundary/corner flows execute without flaky timing dependencies.
  - `T1-F15-03`: All Tier 3 pairwise combinations pass end-to-end.
  - `T1-F15-04`: All Tier 4 real-world scenarios pass end-to-end.
  - `T1-F15-05`: `TEST_READY.md` accurately documents runner commands, coverage counts, and feature checklist.
- **Tier 2 (Boundary & Corner Cases — 5 tests)**:
  - `T2-F15-01`: Opaque-box import audit confirms zero imports from `lib/features/*/data/` in `integration_test/`.
  - `T2-F15-02`: Each test creates an isolated `NativeDatabase.memory()` and temp directory (zero cross-test state pollution).
  - `T2-F15-03`: Stream leak audit verifies every `BleScaleDataSource` created in tests is disposed cleanly.
  - `T2-F15-04`: `flutter analyze integration_test` reports 0 errors/warnings.
  - `T2-F15-05`: Every test contains real assertions against observable outputs (no tautological placeholders).

---

## 4. Tier 3: Cross-Feature Pairwise Combinations (`BLE -> DB -> BIA -> Stats -> UI -> CSV/PDF`)

| ID | Pairwise Combination | Features Covered | End-to-End Verification |
|---|---|---|---|
| `T3-01` | Profile Edit × Live Capture & BIA Recalculation | F3, F6, F8, F9 | Edit user height/target weight on Profile -> capture BLE reading on Live Capture -> verify `CalculatedMetricsData` & Dashboard goal % reflect updated profile. |
| `T3-02` | Live Capture × Dashboard & Analytics Live Refresh | F5, F7, F8, F9, F10 | Seed 7d history -> capture new BLE reading -> navigate to Dashboard & Analytics -> verify 7d SMA, weekly avg/min/max, and 7d delta update immediately. |
| `T3-03` | Multi-Unit BLE (`kg`/`lbs`/`jin`) × Normalized DB & Analytics | F2, F4, F7, F10 | Emit readings normalized from `kg`, `lbs`, `jin` -> verify consistent `weightKg` storage in DB, accurate SMA, and smooth `fl_chart` series. |
| `T3-04` | Analytics Date Window × CSV & PDF Export Parity | F10, F11, F12, F13 | Switch Weekly/Monthly window on Analytics -> export CSV and 1-page PDF for same window -> verify CSV row count & PDF summary match Analytics UI. |
| `T3-05` | ACID Save × Atomic JSON Backup & Fresh-DB Restore | F2, F3, F9, F10, F12 | Capture measurements -> export JSON backup -> boot fresh `NativeDatabase.memory()` -> restore JSON -> verify Dashboard, Analytics, and CSV export match pre-wipe state. |
| `T3-06` | `weightRemoved` Session Reset × Multi-Weigh-In DB Indexing | F2, F4, F5, F8 | Emit reading 1 -> `weightRemoved = true` -> emit reading 2 -> verify 2 distinct timestamp-ordered rows in `RawMeasurements` and `CalculatedMetrics`. |

---

## 5. Tier 4: Real-World Application Scenarios (>=5 End-User Workloads)

1. **`T4-01`: 30-Day Weight-Loss Journey with Water Fluctuations (F1–F14)**
   - User creates profile with `targetWeight`, logs 30 days of realistic weight-loss measurements containing ±1.2 kg daily hydration noise, observes EWMA trend smoothing & real fat/muscle change on Analytics, performs Day 31 live BLE weigh-in, and exports Monthly 1-page PDF + localized CSV.
2. **`T4-02`: Multi-User Household Isolation (F2, F3, F6, F9, F10, F12)**
   - Two household members (adult male & adult female with distinct height/age/target) share the app; each records BLE measurements; verifies strict `(user_id, timestamp)` isolation across Dashboard, Analytics charts, and CSV/PDF exports.
3. **`T4-03`: Mi Smart Scale 1 (Weight-Only `0x181D`) vs. Mi Body Composition Scale 2 (BIA `0x181B`) Mixed History (F4, F6, F7, F9, F10, F12, F13)**
   - User has historical weight-only `0x181D` (`impedance = null`) measurements followed by `0x181B` BIA measurements; verifies Dashboard, Analytics Fat/Muscle chart, CSV nullable cells, and 1-page PDF handle mixed data seamlessly.
4. **`T4-04`: Flaky BLE Hardware Recovery & Leak-Free Session (F5, F8, F9)**
   - Scale connects, emits unstabilized values, disconnects with BLE error mid-weighing, user retries, scale reconnects and completes stabilized + `impedance_completed` reading, Dashboard updates, and leaving Live Capture disposes BLE stream cleanly.
5. **`T4-05`: Offline Device Migration & Weekly Doctor Report Share (F2, F3, F7, F10, F11, F12, F13, F14)**
   - User accumulates 14 days of data, exports atomic JSON backup, restores into a fresh `NativeDatabase.memory()` instance, inspects Weekly Analytics WoW delta, exports Weekly PDF + CSV, and invokes system Share.

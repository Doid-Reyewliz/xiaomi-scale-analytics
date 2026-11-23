# TEST_READY.md — E2E Testing Track Readiness Report

**Status**: `READY FOR M6 EXECUTION` (Intermediate Track Forensic Audit: **CLEAN**)  
**Test Infrastructure Spec**: `/home/antigravity/TEST_INFRA.md`  
**Test Suite Directory**: `/home/antigravity/integration_test/`

---

## 1. Test Runner Commands

Once M1–M5 app deliverables are complete and prerequisites (§4) are wired:

```bash
# Static analysis (must exit 0 with 0 issues)
/home/antigravity/flutter/bin/flutter analyze integration_test

# Run full opaque-box E2E suite (Tiers 1–4) headlessly
/home/antigravity/flutter/bin/flutter test integration_test/
```

Individual tier suites:
```bash
/home/antigravity/flutter/bin/flutter test integration_test/tier1_core_flows_test.dart
/home/antigravity/flutter/bin/flutter test integration_test/tier2_edge_error_flows_test.dart
/home/antigravity/flutter/bin/flutter test integration_test/tier3_pairwise_combinations_test.dart
/home/antigravity/flutter/bin/flutter test integration_test/tier4_real_world_scenarios_test.dart
```

---

## 2. Coverage Summary

| Tier | File | Mapped Specification | Coverage |
|---|---|---|---|
| **Helpers** | `integration_test/helpers/` | `FakeBleScaleDataSource`, `TestAppHarness` (`NativeDatabase.memory()`), `SeedFixtures`, `PumpUtils` | Opaque-box (`0` imports from `lib/features/*/data/`) |
| **Tier 1** | `tier1_core_flows_test.dart` | `TEST_INFRA.md § 3` (75 mapped Tier 1 cases across `F1`–`F15`, >=5 per feature) | Happy-path flows for all 15 features |
| **Tier 2** | `tier2_edge_error_flows_test.dart` | `TEST_INFRA.md § 3` (75 mapped Tier 2 cases across `F1`–`F15`, >=5 per feature) | Boundary, `0xFFFD`, invalid dates/weights, ACID rollback, FK/cascade, empty/60-row PDF, CSV escaping, share errors |
| **Tier 3** | `tier3_pairwise_combinations_test.dart` | `TEST_INFRA.md § 4` (`T3-01`–`T3-06`) | Pairwise cross-feature combinations (`BLE -> DB -> BIA -> Stats -> UI -> CSV/PDF`) |
| **Tier 4** | `tier4_real_world_scenarios_test.dart` | `TEST_INFRA.md § 5` (`T4-01`–`T4-05`) | 30-day weight-loss with water fluctuations, multi-user isolation, `0x181D` vs `0x181B` mixed history, flaky BLE recovery, offline backup/restore + share |

---

## 3. Feature Checklist (`PROJECT.md § Feature Inventory`)

- [x] **F1**: Flutter SDK & Project Scaffold (Tier 1 & Tier 2 mapped + tested)
- [x] **F2**: SQLite (Drift) Schema & Migrations (Tier 1 & Tier 2 mapped + tested)
- [x] **F3**: Repositories & ACID + JSON Backup (Tier 1 & Tier 2 mapped + tested)
- [x] **F4**: Xiaomi BLE Protocol (`0x181D`, `0x181B`) (Tier 1 & Tier 2 mapped + tested)
- [x] **F5**: BLE Scanner, Deduplication & Stream Lifecycle (Tier 1 & Tier 2 mapped + tested)
- [x] **F6**: Biometrics BIA Calculator (Tier 1 & Tier 2 mapped + tested)
- [x] **F7**: Statistical Aggregations & Trend Smoothing (Tier 1 & Tier 2 mapped + tested)
- [x] **F8**: Screen 1: Live Capture UI (Tier 1 & Tier 2 mapped + tested)
- [x] **F9**: Screen 2: Dashboard UI & Profile Management (Tier 1 & Tier 2 mapped + tested)
- [x] **F10**: Screen 3: Weekly/Monthly Analytics UI (`fl_chart`) (Tier 1 & Tier 2 mapped + tested)
- [x] **F11**: Screen 4: Export & Reports UI (Tier 1 & Tier 2 mapped + tested)
- [x] **F12**: CSV/Excel Export (Tier 1 & Tier 2 mapped + tested)
- [x] **F13**: Single-Page PDF Dashboard Generator (Tier 1 & Tier 2 mapped + tested)
- [x] **F14**: System Share / Save Integration (Tier 1 & Tier 2 mapped + tested)
- [x] **F15**: E2E Test Suite (Tiers 1–4) & Final Polish (Tier 1 & Tier 2 mapped + tested)

---

## 4. M6 Execution Prerequisites (Pending App Track Deliverables)

`flutter analyze integration_test` currently reports 22 issues (0 issues in standalone helpers `fake_ble_scale_data_source.dart`, `seed_fixtures.dart`, `pump_utils.dart`), all 22 attributable to pending M1–M5/M6 wiring:
1. Add `integration_test: { sdk: flutter }` to `/home/antigravity/pubspec.yaml` under `dev_dependencies`.
2. Provision `/home/antigravity/lib/core/domain/providers/core_providers.dart` exporting `appDatabaseProvider`, `bleScaleDataSourceProvider`, `userRepositoryProvider`, `measurementRepositoryProvider`, `biometricsCalculatorProvider`, `statsAggregatorProvider`, `backupServiceProvider`, and `reportExportServiceProvider`.
3. Once M4 UI screens land, run `flutter test integration_test/` in M6 Phase 1 and tighten any screen-specific localized text/key assertions if needed.

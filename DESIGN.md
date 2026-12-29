# DESIGN.md — Material 3 Expressive + Native System Theme Architecture

> Reusable, project-agnostic design system & implementation blueprint extracted from **Xiaomi Scale Analytics v1.0.0**. Drop this file into any Flutter or Android Compose project (or attach it to AI coding/design agents like Antigravity or Google Stitch) to reproduce this exact visual language, color fidelity, typography, and UX quality.

---

## 1. Design Philosophy

Combine four interlocking pillars into one cohesive mobile aesthetic:

1. **Native System Material You First** — Never invent an arbitrary brand palette when the OS provides a live wallpaper theme. Read exact Android system color roles directly without distorting or rotating hues.
2. **Material 3 Expressive Geometry & Surfaces** — Borderless tonal container hierarchy (`surfaceContainerLowest` → `surfaceContainerHighest`), generous rounded radii (`28dp` cards, `32dp` sheets, `StadiumBorder` controls), and crisp high-contrast container/on-container pairs.
3. **Full-Bleed Seamless Atmospheric Headers** — Replace boxed `AppBar` chrome with an edge-to-edge top gradient stage bleeding behind the system status bar and dissolving mathematically to 100% `scaffoldBackgroundColor` with zero visible seam.
4. **Rounded Geometric Typography (`Google Sans Flex`)** — Bundle offline variable `Google Sans Flex` with `ROND = 100` and tabular numerals (`tnum`) across every text role for warm, modern Pixel-native legibility.

---

## 2. Color System (Strict Adaptive Material You)

### Hard Rule: Zero Hardcoded Semantic UI Colors
Do **not** hardcode green/red/orange/cyan/blue hex values for badges, status bars, spectrum tracks, chart lines, or highlights. Every UI element must bind directly to `Theme.of(context).colorScheme` (Flutter) or `MaterialTheme.colorScheme` (Compose).

### Native Android Extraction Strategy
Do **not** feed raw system accent swatches into Flutter's `ColorScheme.fromSeed(..., dynamicSchemeVariant: DynamicSchemeVariant.expressive)` — the `expressive` variant rotates secondary/tertiary hues away from the user's real OS theme (e.g., turning a cool slate-blue `#516578` `TONAL_SPOT` wallpaper theme into olive-green and purple).

Instead:
- **Android 14+ (API 34+):** Read the exact OS light and dark color roles directly from `android.R.color.system_*_light` and `android.R.color.system_*_dark` via a lightweight platform `MethodChannel` (Flutter) or `dynamicDarkColorScheme(context)` / `dynamicLightColorScheme(context)` (Compose):
  - `primary`, `onPrimary`, `primaryContainer`, `onPrimaryContainer`
  - `secondary`, `onSecondary`, `secondaryContainer`, `onSecondaryContainer`
  - `tertiary`, `onTertiary`, `tertiaryContainer`, `onTertiaryContainer`
  - `error`, `onError`, `errorContainer`, `onErrorContainer`
  - `surface`, `onSurface`, `onSurfaceVariant`, `surfaceDim`, `surfaceBright`
  - `surfaceContainerLowest`, `surfaceContainerLow`, `surfaceContainer`, `surfaceContainerHigh`, `surfaceContainerHighest`
  - `outline`, `outlineVariant`
  - Inverse roles: Dark uses `system_surface_light` / `system_on_surface_light` / `system_primary_light` (and vice versa for Light).
- **Android 12–13 (API 31–33):** Map `system_accent1..3_*` and `system_neutral1..2_*` tonal swatches directly (matching Jetpack Compose Material 3's dynamic mapping).
- **Fallback (Desktop / Web / Tests / Android < 12):** Use `ColorScheme.fromSeed(seedColor: fallbackSeed, dynamicSchemeVariant: DynamicSchemeVariant.tonalSpot, brightness: brightness)`.
- **Live Refresh:** Invalidate/re-read the system scheme in `didChangePlatformBrightness()` and `didChangeAppLifecycleState(AppLifecycleState.resumed)` so wallpaper changes take effect immediately on resume.

### Reference Palette Example (`TONAL_SPOT`, Seed `#516578`)

| ColorScheme Role | Dark | Light | Primary UI Usage |
| :--- | :--- | :--- | :--- |
| `surfaceContainerLowest` | `#0B0E12` | `#FFFFFF` | `Scaffold.scaffoldBackgroundColor` (root canvas) |
| `surfaceContainerLow` | `#181C20` | `#F2F4F8` | Borderless tonal cards (`28dp`), grouped panels, vital tiles |
| `surfaceContainer` | `#1C2024` | `#ECEEF3` | Navigation rail, nested containers |
| `surfaceContainerHigh` | `#272A2F` | `#E6E8EE` | Floating pill nav bar, circular header icon buttons, dialogs, preview tiles |
| `surfaceContainerHighest` | `#31353A` | `#E0E2E8` | Progress/stage bar tracks, inactive switch track, filled input background |
| `primary` | `#A2C9FE` | `#36618E` | Primary CTAs, `normal`/`good` status, primary chart series, hero gradient tint |
| `onPrimary` | `#003258` | `#FFFFFF` | Text/icons on `primary` solid surfaces |
| `primaryContainer` | `#1C4873` | `#D1E4FF` | Positive/normal pill badges, primary KPI emphasis |
| `onPrimaryContainer` | `#D1E4FF` | `#001D36` | High-contrast text inside `primaryContainer` |
| `secondary` | `#BBC7DB` | `#535F70` | `low`/info status, moving average dashed line |
| `secondaryContainer` | `#3B4858` | `#D7E3F7` | Active floating nav pill, selected `SegmentedButton`, tonal action buttons |
| `onSecondaryContainer` | `#D7E3F7` | `#101C2B` | Active nav icon & label, selected segment text |
| `tertiary` | `#D7BEE4` | `#6B5778` | `high`/caution status, secondary chart series, atmospheric radial bloom |
| `error` / `errorContainer` | `#FFB4AB` / `#93000A` | `#BA1A1A` / `#FFDAD6` | `veryHigh`/critical status, errors, destructive actions |
| `onSurface` | `#E1E2E8` | `#191C20` | Primary headings, body copy, hero numerals |
| `onSurfaceVariant` | `#C3C7CF` | `#43474E` | Secondary descriptions, timestamps, inactive nav icons |
| `outline` / `outlineVariant` | `#8D9199` / `#43474E` | `#73777F` / `#C3C7CF` | Target brackets, subtle dividers (`alpha: 0.55`), outlined buttons |

### 4-Level Semantic Status Mapping
Always derive status colors from the active `ColorScheme` (never static RGB):

| Semantic Level | Foreground | Container Pill | Text/Icon on Container |
| :--- | :--- | :--- | :--- |
| Optimal / Normal / Success | `colorScheme.primary` | `colorScheme.primaryContainer` | `colorScheme.onPrimaryContainer` |
| Low / Info / Secondary | `colorScheme.secondary` | `colorScheme.secondaryContainer` | `colorScheme.onSecondaryContainer` |
| Elevated / Caution / Active | `colorScheme.tertiary` | `colorScheme.tertiaryContainer` | `colorScheme.onTertiaryContainer` |
| Critical / Very High / Error | `colorScheme.error` | `colorScheme.errorContainer` | `colorScheme.onErrorContainer` |

---

## 3. Typography (`Google Sans Flex` Rounded)

### Font Asset & Variable Axes
- **Font:** Bundle `google_sans_flex.ttf` offline (supports Latin & Cyrillic without network or Play Services dependency).
- **Roundness Axis:** Always apply `ROND = 100` (`FontVariation('ROND', 100.0)` in Flutter; `FontVariation.Setting("ROND", 100f)` in Compose) alongside matching `wght` (`400`–`800`).
- **Tabular Figures:** Enable `FontFeature.tabularFigures()` (`tnum`) on all numeric roles (display metrics, KPI cards, deltas, axis labels, dates) so live values never jitter horizontally.

### Type Ramp

| Role | Size | Weight | Tracking | Usage |
| :--- | :--- | :--- | :--- | :--- |
| Hero Metric (`displayLarge`) | `57–64px` | `800` | `-1.8` to `-2.0` | Primary live or latest measurement (unboxed, `FittedBox(scaleDown)`) |
| Screen Title (`headlineMedium`) | `27–28px` | `800` | `-0.7` | Top-left editorial page heading inside gradient header |
| KPI Value (`headlineSmall`) | `24px` | `800` | `-0.6` | Bento metric values & vital tiles |
| Section Heading (`titleMedium`) | `16px` | `700` | `-0.2` | Section titles & card titles |
| Card Subtitle (`titleSmall`) | `14px` | `600` | `0.05` | Subheadings & preview group labels |
| Body (`bodyMedium`) | `14px` | `400` | `0.0` | Primary descriptions & notices |
| Button / Nav Pill (`labelLarge`) | `12.5–14.5px` | `600–700` | `-0.1` to `0.1` | Stadium buttons, active floating nav label |
| Micro-Subtitle (`labelSmall`) | `10.5px` | `600–800` | `0.5` to `0.7` | Uppercase section micro-labels & compact status badges |

---

## 4. Surface Hierarchy & Shape Tokens

Prefer **tonal elevation** over drop shadows or borders:

- **Cards & Grouped Panels (`HorizonPanel`):** `surfaceContainerLow`, **borderless** (`BorderSide.none`), `borderRadius: 28dp`, `padding: 16–18dp`. Tinted highlight cards blend `accentColor.withValues(alpha: 0.14)` over `surfaceContainerLow`.
- **Compact Bento / Vital Tiles:** `surfaceContainerLow` (in body) or `surfaceContainerHigh` (inside gradient header), borderless, `borderRadius: 20–22dp`, `padding: 14–15dp`.
- **Circular Header Action Buttons:** `40×40dp`, `CircleBorder()`, `surfaceContainerHigh`, **no border stroke**, `20dp` icon.
- **Buttons, Chips, Segmented Controls, Progress Bars, Switches:** `StadiumBorder()` (`999dp` radius).
  - Primary CTA: `FilledButton` (`primary` / `onPrimary`)
  - Secondary CTA: `FilledButton.tonal` (`secondaryContainer` / `onSecondaryContainer`)
  - Tertiary CTA: `OutlinedButton` (`surfaceContainerLow` + `outlineVariant` stroke)
  - Status Chips: `surfaceContainerHigh` (inactive) or `*Container` (active), `BorderSide.none`
- **Dialogs:** `surfaceContainerHigh`, `borderRadius: 28dp`.
- **Modal Bottom Sheets:** `surfaceContainerLow`, top corners `32dp`.
- **Dividers:** `outlineVariant.withValues(alpha: 0.55)`, `1dp`, used sparingly inside grouped rows (never as heavy outer card borders).

---

## 5. Signature Components & Layout Recipes

### 5.1 Full-Bleed Seamless Atmospheric Header (`HorizonStageHeader`)
Avoids standard opaque `AppBar`s and prevents the common radial-gradient clipping seam at the bottom edge of headers.

**Mandatory 3-Layer Stack (bottom → top):**
1. **Base 6-Stop Eased Linear Gradient** (`topCenter` → `bottomCenter`, `topAlpha = isDark ? 0.36 : 0.24`):
   - `0.00`: `alphaBlend(primary @ 1.00 * topAlpha, surface)`
   - `0.22`: `alphaBlend(primary @ 0.68 * topAlpha, surface)`
   - `0.45`: `alphaBlend(secondary @ 0.34 * topAlpha, surface)`
   - `0.68`: `alphaBlend(secondary @ 0.13 * topAlpha, surface)`
   - `0.86`: `alphaBlend(secondary @ 0.03 * topAlpha, surface)`
   - `1.00`: `surface` (`Theme.of(context).scaffoldBackgroundColor`)
2. **Asymmetric Radial Bloom** (centered near top-right with clamped `y <= 0.05`, `radius: 1.0`):
   - `0.00`: `secondary @ (isDark ? 0.28 : 0.18)`
   - `0.38`: `primary @ (isDark ? 0.12 : 0.07)`
   - `0.72`: `primary @ (isDark ? 0.03 : 0.015)`
   - `1.00`: `Colors.transparent`
3. **Bottom Seamless Dissolve Scrim** (strictly **above** the radial bloom and **below** foreground content):
   - Vertical linear gradient of `surface` with alphas `[0.0, 0.0, 0.14, 0.42, 0.74, 0.94, 1.0]` at stops `[0.0, 0.34, 0.52, 0.68, 0.82, 0.93, 1.0]`.
   - Mathematically guarantees the bottom pixel row equals `scaffoldBackgroundColor` with near-zero slope — **zero horizontal seam** at any height or aspect ratio.
4. **Top Inset Handling:** Apply `MediaQuery.paddingOf(context).top` inside the header padding so the gradient bleeds behind transparent system status bars (`statusBarColor: Colors.transparent`).

### 5.2 Header Title & Metadata Rule
When a screen header has action buttons on the right plus a title and subtitle/timestamp on the left:
- **DO:** Place title and timestamp in a vertical `Column` inside `Expanded`.
- **DON'T:** Put title and timestamp as two `Flexible` siblings inside a horizontal `Row` — long titles (`Dashboard`, `Analytics`) will collide with timestamps and truncate on narrow screens (`320–390dp`).

### 5.3 Floating Stadium-Pill Toolbar Navigation Bar
Model after Material 3 Expressive `HorizontalFloatingToolbar`:
- **Bottom Scrim:** Full-width vertical gradient (`0% → 78% → 100%` of `scaffoldBackgroundColor`) behind the bar so scrolling content softly disappears beneath it.
- **Outer Pill:** Solid opaque `Material(color: colorScheme.surfaceContainerHigh, shape: StadiumBorder(), elevation: isDark ? 6 : 4)`, **zero border stroke**, `height: 58dp`, `padding: 5dp`, `maxWidth: 420dp`.
- **Tab Layout (Critical Anti-Truncation Rule):**
  - Use `Row(mainAxisSize: MainAxisSize.min)`.
  - Inactive tabs: natural compact width (`minWidth: 42dp`, `horizontal: 9dp`), centered `22dp` outlined icon (`onSurfaceVariant`), wrapped in `Tooltip` + `Semantics`.
  - Active tab: wrapped in `Flexible(child: ...)` (**never** `flex: 2` / `flex: 1` caps!), filled `secondaryContainer` `StadiumBorder` pill, `horizontal: 14dp`, `20dp` filled icon + `6dp` gap + `12.5px w700` `onSecondaryContainer` label (`maxLines: 1, overflow: TextOverflow.ellipsis`).
  - Animate pill expansion with `AnimatedSize` (`340ms`, `Curves.easeOutBack` spring bounce), icon selection pop (`0.72 → 1.0`, `360ms`, `Curves.easeOutBack`), and tactile press bounce (`1.0 ↔ 0.90`, `220ms`, `Curves.easeOutBack`), bypassed cleanly when `reducedMotion == true`.
- **Tab Screen Transitions (`_BounceBranchContainer`):** Keep all branches mounted (preserving state/scroll) while animating tab switches with a directional spring-bounce slide (`±5.5% → 0%`, `Curves.easeOutBack`, `380ms`), subtle scale pop (`0.965 → 1.0`, `Curves.easeOutBack`), and fast cross-fade (disabled under reduced motion).
- **Scroll Clearance:** Every scrollable screen body must include `bottom: MediaQuery.paddingOf(context).bottom + 108` so bottom cards/buttons never hide behind the floating pill.
- **Adaptive Tablet/Desktop Breakpoint:** At `width >= 840dp`, automatically switch from the floating pill dock to a standard Material 3 `NavigationRail`.

### 5.4 Symmetric Grids Over Ragged Wraps
- **Preview & KPI Summaries:** Use explicit 2-column `Row(children: [Expanded(...), SizedBox(10), Expanded(...)])` Bento grids rather than `Wrap`.
- **Action Button Groups:** Pair primary/secondary actions in equal-width `Row`s (`Expanded` × 2) or full-width stacked `Column(crossAxisAlignment: CrossAxisAlignment.stretch)` when labels are long or localized (e.g., Russian).
- **Avoid Duplicate Data:** Never repeat a date range pill inside a preview grid when the date range selector directly above already displays it.
- **Full-Width Top Controls:** Expand `SegmentedButton` (`expandedInsets: EdgeInsets.zero`) and filter pickers to align cleanly with the `16dp` outer rail of body cards.

### 5.5 Data Visualization & Custom Gauges
- **Spectrum Ruler (`HorizonSpectrumBar`):** `8dp` rounded gradient track (`secondary → primary → tertiary → error`), `outline` vertical `[Target]` brackets, and a 3-ring handle thumb (`activeColor @ 22%`, `surfaceContainerLowest` ring, `activeColor` core).
- **Proportional Stage Bars (`HorizonStageBar`):** `9–10dp` rounded fill (`colorForNormScheme`) inside `surfaceContainerHighest` track with `[Optimal]` tick brackets (`outline @ 65%`). Tapping a row expands norm range & explanation smoothly.
- **Interactive Charts:** Edge-to-edge area curve inside the gradient header (`primary` solid + subtle vertical area fade, `secondary` dashed moving average), paired with an accessible point-inspector bar (`<` previous, readout, `>` next, clear) so users don't need precise touch dragging to inspect values.

### 5.6 Adaptive App Icon Guidelines
- **Canvas:** `108×108dp` vector XML with foreground artwork centered cleanly inside the **`66dp` safe zone** (`26..82`) so circle, squircle, and teardrop OS masks never clip it.
- **Foreground:** Crisp high-contrast minimalist geometric silhouette (1–2 recognizable metaphors max; avoid tiny corner dots or micro-text).
- **Background:** Soft diagonal gradient + subtle asymmetric radial bloom matching the app's default tonal seed.
- **Monochrome (`ic_launcher_monochrome.xml`):** Dedicated single-color bold vector outline for Android 13+ Material You themed icons.

---

## 6. Motion, Resilience & Accessibility Guardrails

1. **Reduced Motion (`MediaQuery.disableAnimationsOf(context)`):**
   - Set all animation durations to `Duration.zero`.
   - **Never** wrap toggling sections in `AnimatedSize` when reduced motion is active — return the expanded widget or `SizedBox.shrink()` directly (prevents Flutter `RenderAnimatedSize` mutation assertions under `disableAnimations: true`).
   - Replace indeterminate spinners/progress bars (`value: null`) with static determinate indicators (`value: 0.5`).
2. **Test-Friendly Animations:** Avoid unbounded `AnimationController.repeat()` loops in production widgets; prefer finite `TweenAnimationBuilder` (`300–900ms`, `Curves.easeOutCubic`) so `pumpAndSettle()` completes reliably.
3. **Screen-Reader Discipline:** Isolate live-updating telemetry from chatty announcements; call `SemanticsService.sendAnnouncement(...)` **once** when a measurement or action commits — never on every intermediate tick or chart scrub.
4. **Small Viewport Safety (`320×568`):**
   - Wrap hero figures and large KPI values in `FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft)`.
   - Put `maxLines: 1, overflow: TextOverflow.ellipsis` on button labels, nav labels, and tile headers.
   - Always test critical screens at `Size(320, 568)` in widget tests to guarantee zero `RenderFlex` overflow exceptions.
5. **Localization Readiness (EN / RU / Multi-Locale):** Budget +30–40% horizontal text expansion for Russian/German labels; use symmetric full-width buttons or `Expanded` pairs rather than fixed-width chips.

---

## 7. Quick-Start Adoption Checklist for a New Project

- [ ] Copy `google_sans_flex.ttf` into `assets/fonts/` and register family `GoogleSansFlex` in `pubspec.yaml` (or `res/font/` in Compose).
- [ ] Copy native Android `getSystemColorSchemes` handler (`MainActivity.kt`) and `systemColorSchemesProvider` (`app.dart`), refreshing on brightness & lifecycle resume.
- [ ] Configure `ThemeData(useMaterial3: true, fontFamily: 'GoogleSansFlex', scaffoldBackgroundColor: colorScheme.surfaceContainerLowest)` with `ROND = 100` across all 15 `TextTheme` styles and `StadiumBorder` / `28dp` / `32dp` shapes.
- [ ] Enforce strict `ColorScheme` norm/status helpers (`primary` / `secondary` / `tertiary` / `error` + `*Container` / `on*Container`) — run a grep check to confirm zero stray hardcoded UI hex colors.
- [ ] Copy `HorizonStageHeader`, `HorizonPanel`, `HorizonGlassButton`, `HorizonSectionLabel`, and the floating stadium-pill nav bar shell.
- [ ] Add `MediaQuery.paddingOf(context).bottom + 108` scroll padding on every top-level screen.
- [ ] Create `108×108` vector adaptive icons (`background`, `foreground`, `monochrome`) centered in the `66dp` safe zone.
- [ ] Add widget tests covering `320×568` overflow, `disableAnimations: true`, and tab navigation via `find.byTooltip(...)`.

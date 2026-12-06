# Subzilla Wrapped — year-in-review stories

## Context
User wants "Spotify Wrapped" in the app. Goal (user-decided): **sharing / growth** — people post their recap, others discover the app. App has no usage data, so stories are about money, dates, categories. Offline-first, no backend.

## Decisions (user)
- Goal: share-first. End slide = share card rendered to PNG, shared via `share_plus`.
- Timing: **Dec 1 – Jan 31 event**. Home banner auto-opens once per season; entry in Analytics during the window. Hidden if <3 months with charges in the year.
- Privacy: share card hides amounts by default; "Show amounts" toggle adds them.
- Approach A: all custom Flutter. Pure stats function + own story player + `RepaintBoundary` capture. No new deps.

## Approaches considered
- **A (picked):** custom player, pure `buildWrapped()`; full design control, no deps, captured image = screen.
- B: `story_view` package — less code, less control, extra dep. Rejected.
- C: server-rendered images — conflicts with offline-first. Rejected.

## Non-goals / anti-goals
- No fetched data, no analytics/tracking, no new persistence DB, never touch `subs.db` `destroyKey`.
- Not a replacement for Analytics screen.
- Failure even if it works: share card leaking amounts without user opting in; crash/blank slides for sparse data.

## Design

### 1. Stats (pure, TDD) — `lib/models/wrapped.dart`
`WrappedStats? buildWrapped(List<SubSlice> subs, SettingsViewModel settings, DateTime now)` → null when not eligible.
- Year: `now.month == 1 ? now.year - 1 : now.year`. Window Jan 1 .. min(Dec 31, today).
- Per sub charges in window: use `paymentDates` (stops at `cancelledAt`) with high limit, filtered to window; price each via `priceOn(d)`; share via `/ people`; convert via `settings.toMain(amount, settings.currencyOf…)` (`lib/models/money.dart`). Charges with no rate → collected in `missingCurrencies`, excluded.
- **Paused subs**: no pause date stored → excluded (my call).
- Category: `sub.category ?? sub.brand?.category ?? 'Other'`.
- Fields (freezed or plain immutable class, typed — no Maps): `year`, `total`, `subCount` (subs with ≥1 charge), `monthlyAvg`, `topSub` (+amount, share %), `topCategory` (+%), `categoryShares` list, `monthTotals` (12 doubles), `peakMonth`, `newSubs` (startDate in year), `priceHikes` (from `priceChanges` with `at` in year and to>from), `cancelled` (cancelledAt in year) + `savedTotal` (`savedSinceCancel` capped at window), `persona`, `missingCurrencies`.
- Eligibility: ≥3 distinct months with a charge.
- Persona enum: `minimalist` (≤3 subs), `collector` (≥10), `streamer` (top cat Streaming/Music ≥50%), `gamer`, `worker` (Productivity/AI/Cloud/Developer ≥50%), `balanced` fallback. Order of rules fixed in code + tests.
- Fun equivalence on total slide: "≈ N coffees/month" uses a fixed per-currency constant table, omitted if currency not in table (builder may drop if messy).

### 2. Season + seen flag
- `SettingsViewModel.wrappedSeenYear` (`int?`, nullable → safe for stored JSON). `SettingsController.markWrappedSeen(int year)`. Run build_runner.
- `isWrappedSeason(now)`: month 12 or 1.

### 3. Screen — `lib/screens/wrapped_screen.dart`
- Route `Routes.wrapped` (`/wrapped`) **outside** the shell (like `/subscription`), full-screen, dark immersive, `SafeArea`.
- `WrappedScreen` (`HookConsumerWidget`): reads `subsControllerProvider`, `settingsControllerProvider`, computes stats once.
- Story player: `PageView` (no user swipe physics; controlled), tap right/left third = next/prev, long-press = pause, top segmented progress bars driven by one `AnimationController` (~6s/slide), close button. Respect `MediaQuery.disableAnimations` (no auto-advance/entrance anims).
- Slides (widget classes, each skipped when data empty): Intro → Total → TopSub (big `BrandLogo`) → TopCategory (reuse `pie_chart.dart` if fits) → PeakMonth (reuse `bar_chart.dart` or simple 12 bars) → NewSubs (logo row) → PriceHikes → CutAndSaved → Persona → ShareCard.
- Visuals: per-slide bold gradient from theme `ColorScheme` + brand color on brand slides; large display type; staggered entrance (`flutter-animations` skill). Follow `PRODUCT.md` + impeccable skill.
- Opening screen calls `markWrappedSeen(year)`.

### 4. Share card
- `ShareCard` inside `RepaintBoundary` with 9:16 fixed logical size (story format), app name + "Made with Subzilla" + Play Store link text.
- Shows persona, top sub, top category, sub count; `Show amounts` `SwitchListTile`-style toggle adds total + monthly avg.
- Share button: `boundary.toImage(pixelRatio: 3)` → PNG bytes → temp file (`path_provider`) → `SharePlus.instance.share(ShareParams(files: [XFile(...)], text: …))` — same pattern as `lib/widgets/menu_bar.dart:110`.

### 5. Entry points
- Home: `_WrappedBanner` above list in `lib/screens/home_screen.dart` when season && stats != null; auto-push `/wrapped` once if `wrappedSeenYear != year` (post-frame, only after `AppStartup` ready, not while app-lock prompt). Banner stays tappable all season.
- Analytics: header tile "Your 2026 Wrapped" in `lib/screens/analytics_screen.dart` during season.

### 6. i18n
All strings under `wrapped.*` in `assets/translations/en.json` + `tr.json` (persona names/taglines, slide copy with plural forms).

## Critical files
- New: `lib/models/wrapped.dart`, `lib/screens/wrapped_screen.dart`, `lib/widgets/wrapped/*` (slides, player, share card), `test/models/wrapped_test.dart`, `test/screens/wrapped_screen_test.dart`.
- Edit: `lib/models/settings_view_model.dart`, settings controller, `lib/config/router_config.dart`, `lib/screens/home_screen.dart`, `lib/screens/analytics_screen.dart`, translations.
- Reuse: `billing.dart` (`paymentDates`, `priceOn`, `priceChanges`, `savedSinceCancel`), `money.dart` (`toMain`, `currencyOf`), `BrandLogo`, `pie_chart.dart`/`bar_chart.dart`, share pattern in `menu_bar.dart`.

## Execution
TDD on `buildWrapped` first (yearly/weekly/monthly subs, price change mid-year, cancelled mid-year, shared cost, missing rate, paused excluded, Jan → previous year, ineligible <3 months, persona rules). Then screen via `superpowers:subagent-driven-development` (stats / player+slides / share+entries+i18n as tasks).

## Verification
- `flutter test test/models/wrapped_test.dart`, then full `flutter test`.
- Widget test: slides skip when empty, toggle hides/shows amounts on share card, tap advances.
- `flutter analyze --fatal-infos --fatal-warnings`; `dart run build_runner build -d`.
- Run app (Dart MCP hot restart), fake date not needed: today is Dec 6 → season active. Walk all slides, share to device, check PNG looks right in light/dark, TR locale.

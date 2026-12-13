# PROJECT KNOWLEDGE BASE

**Updated:** 2026-12-12
**Live:** https://betterimposter.vercel.app

## OVERVIEW
Better Imposter (code name BetterImposter, app id `app.betterimposter`) is a single-package Flutter app for iOS, Android, and web. Riverpod owns setup/game state, GoRouter owns navigation, and the shipped word corpus lives in `assets/words/*.json`.

## STRUCTURE
```text
.
├── lib/                 # app code: app shell, core helpers, feature modules
├── assets/words/        # shipped category JSON dataset
├── test/                # widget + unit tests
├── integration_test/    # end-to-end app flow tests
├── test_driver/         # flutter drive entrypoint
├── android/ ios/ web/   # platform shells and web host assets
├── PRD.md               # strongest product + constraint source
├── SETUP.md             # local run/build/deploy guide
├── tool/                # deploy_web.sh, screenshot harness, brand SVG masters
└── vercel.json          # static deploy config for prebuilt build/web
```

## WHERE TO LOOK
| Task | Location | Notes |
|------|----------|-------|
| App boot | `lib/main.dart`, `lib/app.dart` | `ProviderScope` → `BetterImposterApp` → `MaterialApp.router` |
| Route wiring | `lib/core/router/` | `AppRoutes` constants + `buildAppRoutes(...)` |
| Setup flow | `lib/features/setup/` | player validation, category selection, `GameConfig` building |
| Game flow | `lib/features/game/` | reveal/discussion state machine, timer, seen-word tracking |
| Category/data layer | `lib/features/categories/` | JSON parsing, schema enforcement, random word selection |
| How to Play | `lib/features/how_to_play/presentation/` | static rules screen, no network deps |
| Settings | `lib/features/settings/presentation/` | rules, legal, feedback and source links; uses `lib/core/config/app_links.dart` and `url_launcher` |
| Dataset edits | `assets/words/` | filename/id contract, hint quality, global uniqueness |
| Widget + unit tests | `test/` | heavy `Key(...)` usage; some files mix widget and plain tests |
| Integration flow | `integration_test/` | router reset + Riverpod keep-alive pattern |

## LOCAL AGENTS HIERARCHY
Read the nearest child file when working in these areas:

| Path | Local focus |
|------|-------------|
| `lib/features/setup/` | setup state, validation, start-game contract |
| `lib/features/game/` | game phase logic, timer behavior, reveal/discussion rules |
| `lib/features/categories/` | repository/data-model contract |
| `assets/words/` | JSON schema + content quality rules |
| `test/` | widget/unit test placement and style |
| `integration_test/` | end-to-end helper patterns and state reset |

## CODE MAP

| Symbol | Type | Location | Role |
|--------|------|----------|------|
| `gameProvider` | `StateNotifierProvider` | `lib/features/game/providers/game_provider.dart` | Phase machine, timer, seen-word tracking, imposter assignment |
| `setupProvider` | `StateNotifierProvider` | `lib/features/setup/providers/setup_provider.dart` | Player/category validation, `GameConfig` building |
| `CategoriesRepository` | class | `lib/features/categories/data/categories_repository.dart` | JSON asset loading, schema validation, random word selection |
| `GameState` | immutable class | `lib/features/game/models/game_state.dart` | `copyWith`-only mutations; phases: reveal→discussion→voting→ended |
| `GameConfig` | immutable class | `lib/features/setup/models/game_config.dart` | Setup output contract consumed by game layer |
| `Category` / `WordEntry` | immutable classes | `lib/features/categories/models/` | JSON schema contracts (one single-word hint per word) |
| `Player` | immutable class | `lib/features/game/models/player.dart` | Per-player state: id, name, imposter flag, assigned word |
| `AppRoutes` | static constants | `lib/core/router/app_routes.dart` | Canonical route paths (`/`, `/reveal`, `/discussion`, `/voting`, `/round-end`, `/settings`, `/how-to-play`) |
| `appRouter` | `GoRouter` singleton | `lib/core/router/app_router.dart` | Global router; initial location `/`; voting route has Riverpod redirect guard |
| `buildAppRoutes(...)` | function | `lib/core/router/app_router.dart` | Route graph factory; `enableSetupPulseAnimation` flag is kept for compatibility and is a no-op |
| `AppTheme.caseFile` | `ThemeData` | `lib/core/theme/app_theme.dart` | "Case File" theme: ink background, bone text, paper cards, one red (only theme) |
| `ConfirmQuitScope` | widget | `lib/core/widgets/confirm_quit_scope.dart` | Centralized back-nav handler for all gameplay screens |
| `kAllCategories` | `List<CategoryMeta>` | `lib/features/setup/providers/setup_provider.dart` | Synchronous display manifest for all 25 bundled categories |

## CONVENTIONS
- `lib/core/` is shared shell code; business behavior lives in feature modules.
- `SetupNotifier` builds `GameConfig`; `GameProvider` owns phase transitions, timer behavior, imposter assignment, and seen-word reuse.
- Route strings live in `AppRoutes`; route construction lives in `buildAppRoutes(...)`.
- Tests prefer stable `Key(...)` selectors over text-only assertions.
- Data rules are enforced by tests: 25 category files, `>=30` words each, one non-empty single-word hint per word, no duplicate words across the full dataset.
- `PRD.md` carries many non-obvious product rules; it is more specific than the generic `README.md`.

## ANTI-PATTERNS (THIS PROJECT)
- Do not hardcode route strings; use `AppRoutes`.
- Do not mutate `GameState`; update via provider actions and `copyWith`.
- Do not auto-end the game when the timer reaches 0.
- Do not change the asset schema shape (`id`, `displayName`, `words[]`, one `hint` string).
- Do not add child `AGENTS.md` files that merely repeat root content; child files should be delta-only.

## UNIQUE STYLES
- Current UI is the dark "Case File" design (`AppTheme.caseFile`): ink scaffold, cream paper cards, redaction bars, red stamps. Older PRD theme text still mentions a lighter aesthetic, so confirm intent before restyling.
- `buildAppRoutes(enableSetupPulseAnimation: ...)` and `SetupScreen(enablePulseAnimation: ...)` remain for call-site compatibility. The Case File design has no looping animation, so both flags do nothing.
- Gameplay back navigation is centralized through `ConfirmQuitScope`, not screen-specific back handlers.
- Integration tests keep `gameProvider` alive and reset the singleton router before each run.

## DESIGN SYSTEM
- Tokens live in `lib/core/theme/`: `AppColors` (ink, ink2, ink3, line, bone, fog, paper, paperLine, paperInk, signal, signalDim, amber, mint), `AppText` (display, title, body, button, mono label styles), `AppSpace`, `AppRadii`, `AppDurations`, `AppMotion`. `app_theme.dart` re-exports them and builds `AppTheme.caseFile`. Never hardcode hex colours or font names in features.
- Fonts are bundled TTFs under `assets/fonts/<family>/` (BarlowCondensed for display, Barlow for body and buttons, IBMPlexMono for labels and digits), each with its OFL.txt. The app must work offline, so there is no runtime font fetching and no `google_fonts`.
- Shared widgets in `lib/core/widgets/`, one per file: `SectionLabel`, `PaperCard`, `RedactionBar`, `Stamp`, `PrimaryButton`, `SecondaryButton`, `SuspectChip`, `MonoCounter`, `ResponsiveFrame` (max width 480). Reach for these before writing a new one-off widget.
- Motion: page transitions are fade plus 16px slide, 220ms (`CaseFilePageTransitionsBuilder`). Redaction lift 160ms, stamp slam 200ms with `HapticFeedback.heavyImpact`. Selections use `HapticFeedback.selectionClick`, reveal press uses `mediumImpact`. No looping or decorative animation except the discussion timer. Check `AppMotion.reduced(context)` and jump to the end state when it is true.
- Reveal is hold-to-read: the secret is built only while the card is held, so it never sits in the widget tree when hidden. Tests use `tester.startGesture` on `reveal.tapCard`.
- Screenshot harness for design review: `flutter test tool/screenshots/screens_test.dart` writes PNGs to `build/screenshots/`. It lives outside `test/` so `flutter test` skips it, and it loads the bundled fonts for real.

## COMMANDS
```bash
flutter pub get
flutter analyze
flutter test
flutter test test/widget/
flutter test test/unit/
flutter test tool/screenshots/screens_test.dart   # design review PNGs in build/screenshots/
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_flow_test.dart -d chrome
flutter build web --release
tool/deploy_web.sh --prod   # clean build, analyze, test, deploy to Vercel
```

## NOTES
- No CI workflow files are committed; `SETUP.md` only contains an example GitHub Actions workflow.
- Web deploys are prebuilt: Vercel's image has no Flutter SDK, so `tool/deploy_web.sh` builds locally and `.vercelignore` uploads only `build/web`. The Vercel project is `betterimposter` (not git-connected). Unset any stale `VERCEL_TOKEN` env var before using the CLI.
- Always `flutter clean` before a release web build. A cached `web_plugin_registrant.dart` once shipped without `shared_preferences` and the app hung on the splash screen in release only.
- `vercel.json` rewrites unknown paths to the app; real files win, so `web/privacy/index.html` and `web/terms/index.html` serve the legal pages at `/privacy` and `/terms`.
- Categories load per file (one fetch each on web). `CategoriesRepository` caches them and `preload()` runs when setup first builds.
- Android release signing reads `android/key.properties` (gitignored) and falls back to debug keys when it is missing.
- `analysis_options.yaml` only includes `flutter_lints`; the only local suppressions are in `test/widget/navigation_smoke_test.dart`.
- `SETUP.md` documents the current Chrome-based `flutter drive` flow and requires ChromeDriver on port 4444; `PRD.md` is stale on this point when it says web integration_test is unsupported.

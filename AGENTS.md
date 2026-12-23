# PROJECT KNOWLEDGE BASE

**Updated:** 2026-12-22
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
├── docs/                # MOBILE_RELEASE.md: App Store and Play release guide
├── .github/workflows/   # CI: tests, web, Android and iOS release builds
├── PRD.md               # strongest product + constraint source
├── SETUP.md             # local run/build/deploy guide
├── store/play/          # Google Play listing text and graphics
├── tool/                # deploy_web.sh, screenshot harness, brand image renderer
└── vercel.json          # static deploy config for prebuilt build/web
```

## WHERE TO LOOK
| Task | Location | Notes |
|------|----------|-------|
| App boot | `lib/main.dart`, `lib/app.dart` | `ProviderScope` → `BetterImposterApp` → `MaterialApp.router` |
| Route wiring | `lib/core/router/` | `AppRoutes` constants + `buildAppRoutes(...)` |
| Setup flow | `lib/features/setup/` | player validation, category selection, `GameConfig` building |
| Look and feel | `lib/core/theme/`, `lib/core/art/`, `lib/core/widgets/` | fields, painted art, shared widgets; see DESIGN SYSTEM |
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
| `AppTheme.offCentre` / `forField(...)` | `ThemeData` | `lib/core/theme/app_theme.dart` | The only theme, built per colour field |
| `AppField` | immutable class | `lib/core/theme/app_colors.dart` | One poster ground plus every colour allowed on it: `home`, `hidden`, `talk`, `alarm`, `won`, `sheet` |
| `Token` / `RingMark` / `RingBackdrop` | widgets | `lib/core/art/` | Painted art: player discs, crew and imposter marks, background rings |
| `SecretDisc` | widget | `lib/features/game/presentation/widgets/secret_disc.dart` | The hold-to-read disc; carries the secrecy rules |
| `ConfirmQuitScope` / `QuitButton` | widgets | `lib/core/widgets/confirm_quit_scope.dart` | Back-nav handler and visible quit action for gameplay screens (iPhones have no system back) |
| `KeepAwake` | widget | `lib/core/widgets/keep_awake.dart` | Ref-counted wakelock for reveal, discussion and voting |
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
- The UI is the "Off-Centre" poster design (`AppTheme.offCentre`): flat colour fields, patterned player discs, and concentric rings that slip out of line for the imposter. Older PRD theme text describes earlier looks, so do not restyle from it.
- `buildAppRoutes(enableSetupPulseAnimation: ...)` and `SetupScreen(enablePulseAnimation: ...)` remain for call-site compatibility. Nothing loops on Setup, so both flags do nothing.
- Gameplay back navigation is centralized through `ConfirmQuitScope`, not screen-specific back handlers.
- Integration tests keep `gameProvider` alive and reset the singleton router before each run.

## DESIGN SYSTEM
- One idea runs through everything: rings that share a centre mean crew, rings that slip off centre mean imposter. It is the O in the wordmark, the app icon, the art behind the secret, the background rings and the verdict. Draw it only with `paintRings` / `RingMark` in `lib/core/art/rings.dart`, and use it for nothing else.
- Colour is by field, and fields carry meaning. `AppField.hidden` (dark) means the phone is private: reveal and voting. Bright fields belong to the whole table: `home` cobalt, `talk` pink, `alarm` tomato (last 30 seconds, last chance, imposter win), `won` butter (crew win), `sheet` for dialogs. Do not put a private screen on a bright field or the reverse.
- Wrap screens in `FieldScaffold(field: ...)`. Shared widgets read `AppField.of(context)`, so features never hardcode hex colours or font names. `test/unit/core/theme/app_field_test.dart` enforces 4.5:1 text and 3:1 controls; add new fields there.
- Players are tokens: ten discs in `kTokens`, one per seat, each with its own pattern so nobody relies on colour. The seat index comes from entry order and says nothing about roles.
- Type: Bowlby One for display, always in capitals (its lower case clogs at small sizes), and Atkinson Hyperlegible for everything else, 15px minimum. Both are bundled TTFs under `assets/fonts/<family>/` with their OFL.txt. The app must work offline, so there is no runtime font fetching and no `google_fonts`.
- Shared widgets in `lib/core/widgets/`, one per file: `FieldScaffold`, `ActionBar` (sticky bottom bar), `PrimaryButton`, `SecondaryButton`, `PillChip`, `Panel`, `SectionHeader`, `PhaseHeader`, `FitName` (big player names that never overflow), `Wordmark`, `ResponsiveFrame` (max width 480). Setup splits into poster and form from 900px wide.
- Reveal is hold-to-read: the secret is built only while the disc is held. Crew and imposter must match in layout, colour, brightness, timing and haptics; only the words and the near-invisible rings differ. `test/widget/reveal_secrecy_test.dart` compares the two screens.
- Motion: page transitions 220ms, disc opening 180ms, vote count 3.2s, token flip 900ms with one `heavyImpact`. Nothing loops except the discussion timer. Check `AppMotion.reduced(context)` and jump to the end state when it is true.
- Icons, splash and link preview are rendered from the app's own painters: `flutter test tool/brand/render_test.dart`, then `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`. Afterwards restore `ios/Runner.xcodeproj/project.pbxproj` (the icon tool corrupts `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS`) and `web/favicon.png` (it overwrites the simplified one).
- Screenshot harness for design review: `flutter test tool/screenshots/screens_test.dart` writes PNGs to `build/screenshots/`. It lives outside `test/` so `flutter test` skips it, and it loads the bundled fonts for real. `test/widget/layout_stress_test.dart` covers every screen at small, landscape, web and large-text sizes with ten long names.

## COMMANDS
```bash
flutter pub get
flutter analyze
flutter test
flutter test test/widget/
flutter test test/unit/
flutter test tool/screenshots/screens_test.dart   # design review PNGs in build/screenshots/
flutter test tool/brand/render_test.dart          # icon, splash, favicon and og.png masters
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_flow_test.dart -d chrome
flutter test integration_test/app_flow_test.dart -d emulator-5554   # same flows on Android
flutter build web --release
tool/deploy_web.sh --prod   # clean build, analyze, test, deploy to Vercel
```

## NOTES
- `.github/workflows/ci.yml` runs analyze and tests, then compiles release builds for web, Android (debug-signed) and iOS (unsigned). It does not deploy. Its Flutter version is pinned; bump it with the local SDK.
- Android Gradle, AGP and Kotlin versions follow the template of the Flutter version in use. Check them after every Flutter upgrade, since Flutter refuses versions below its minimum.
- iOS uses the UIScene lifecycle (`UIApplicationSceneManifest` plus `FlutterImplicitEngineDelegate`). Apps built with Xcode 27 do not launch without it.
- `android:allowBackup` is false because the privacy policy says player names never leave the device.
- Web deploys are prebuilt: Vercel's image has no Flutter SDK, so `tool/deploy_web.sh` builds locally and `.vercelignore` uploads only `build/web`. The Vercel project is `betterimposter` (not git-connected). Unset any stale `VERCEL_TOKEN` env var before using the CLI.
- Always `flutter clean` before a release web build. A cached `web_plugin_registrant.dart` once shipped without `shared_preferences` and the app hung on the splash screen in release only.
- `vercel.json` rewrites unknown paths to the app; real files win, so `web/privacy/index.html` and `web/terms/index.html` serve the legal pages at `/privacy` and `/terms`.
- Categories load per file (one fetch each on web). `CategoriesRepository` caches them and `preload()` runs when setup first builds.
- Android release signing reads `android/key.properties` (gitignored) and falls back to debug keys when it is missing.
- `analysis_options.yaml` only includes `flutter_lints`; the only local suppressions are in `test/widget/navigation_smoke_test.dart`.
- `SETUP.md` documents the current Chrome-based `flutter drive` flow and requires ChromeDriver on port 4444; `PRD.md` is stale on this point when it says web integration_test is unsupported.

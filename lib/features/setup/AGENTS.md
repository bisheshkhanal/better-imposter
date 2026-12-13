# SETUP FEATURE NOTES

Scope: local delta from the repo root `AGENTS.md`.

## OVERVIEW
`lib/features/setup/` owns pre-game input: players, categories, options, and `GameConfig` creation.

## WHERE TO LOOK
- `providers/setup_provider.dart` — source of truth for limits, category metadata, validation, and `buildGameConfig()`.
- `presentation/setup_screen.dart` — UI wiring, stable widget keys, and the handoff into `gameProvider.startGame(...)`.
- `models/game_config.dart` — setup output contract consumed by the game layer.

## CONVENTIONS
- Keep validation rules in `SetupNotifier`; widgets should render errors, not invent new validation logic.
- `kAllCategories` is the synchronous display manifest for all 25 bundled categories; keep its ids aligned with `assets/words/*.json` and `CategoriesRepository`.
- `canStartGame()` is the quick gate; `buildGameConfig()` is the final contract.
- Long names are stored in full but truncated for display with `truncateDisplayName(...)`.
- Test wrappers usually pump `SetupScreen(enablePulseAnimation: false)`. The flag is a no-op now (no looping animation) and stays for compatibility.
- The timer duration is a chip group (`options.timerDuration`) with `options.timerPreset.<seconds>` and `options.timerPreset.custom` chips. The page is a `SingleChildScrollView` plus sticky bottom bar, so tests that tap controls near the top still call `ensureVisible` first.
- `SetupState.copyWith` takes callbacks for the nullable error strings (`validationError`, `categoryError`, `optionsError`). Omitting the argument means "unchanged"; clear with `() => null`, set with `() => 'msg'`.
- `hasValidPlayers()` and `canStartGame()` are separate on purpose. Start is disabled only for invalid players; tapping Start with no categories and too few custom words sets `optionsError` via `validateAndSetOptionsError()`.
- `kMaxPlayers` caps setup at 10 players. Both the UI action and provider enforce the cap.
- `SetupStorage` loads synchronously and saves asynchronously after setup mutations. Production overrides `setupStorageProvider` with `SharedPreferencesSetupStorage`; the default no-op storage keeps tests isolated.
- `resetForNewGame()` and `resetForSamePlayers(names)` retain the remembered party setup. Quit keeps saved names and settings. `clearPlayers()` is the explicit action that clears players, settings, and stored preferences.
- Custom words are deduped (trimmed, case-insensitive) twice: the unique count gates `kMinCustomWords`, and `GameProvider._buildWordPool` drops custom words that duplicate category words.

## ANTI-PATTERNS
- Do not drop `kMinPlayers`, `kMinCustomWords`, or timer clamp rules.
- Do not duplicate category ids or add a new category only in UI metadata.
- Do not move setup-to-game logic out of `buildGameConfig()` / `gameProvider.startGame(...)` into ad hoc widget code.
- Do not remove stable keys like `setup.playerNameField.*`, `setup.addPlayer`, or `setup.startGame`; tests depend on them.

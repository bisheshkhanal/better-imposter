# GAME FEATURE NOTES

Scope: local delta from the repo root `AGENTS.md`.

## OVERVIEW
`lib/features/game/` owns the runtime game loop: role assignment, secret-word selection, reveal flow, discussion flow, and timer behavior.

## WHERE TO LOOK
- `providers/game_provider.dart` — phase machine, timer lifecycle, seen-word tracking, injected randomness/repository seams.
- `models/game_state.dart` and `models/player.dart` — immutable runtime state.
- `presentation/reveal_screen.dart` — tap-to-reveal state machine and handoff to discussion.
- `presentation/discussion_screen.dart` — turn advancement, timer pause/resume, confirmed reveal-word action.
- `presentation/voting_screen.dart` — imposter voting UI, Riverpod state-driven vote collection.
- `presentation/round_end_screen.dart` — end-of-round UI boundary.

## CONVENTIONS
- Business rules live in `GameProvider`; screens keep only ephemeral UI state.
- `Random` and `CategoriesRepository` stay injectable for tests; production defaults live in the provider factory.
- Seen-word reuse is session-aware via `_seenWords`; preserve that behavior when changing selection logic.
- Gameplay screens use `ConfirmQuitScope` instead of bespoke back handling.
- Timer starts only when reveal transitions into discussion.

## ANTI-PATTERNS
- Do not auto-end the game at timer 0; discussion continues with `remainingSeconds == 0`.
- Do not make `GameState` mutable or bypass `copyWith`.
- Do not show the next-player action before the reveal card has been shown and re-hidden.
- Do not replace provider-owned phase changes with direct route jumps alone; route changes should reflect provider state.
- Avoid expanding silent failure paths; wakelock currently fails open, but new gameplay logic should surface errors explicitly when possible.

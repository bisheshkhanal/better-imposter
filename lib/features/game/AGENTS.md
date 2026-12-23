# GAME FEATURE NOTES

Scope: local delta from the repo root `AGENTS.md`.

## OVERVIEW
`lib/features/game/` owns the runtime game loop: role assignment, secret-word selection, reveal flow, discussion flow, and timer behavior.

## WHERE TO LOOK
- `providers/game_provider.dart`: phase machine, timer lifecycle, seen-word tracking, injected randomness/repository seams.
- `models/game_state.dart` and `models/player.dart`: immutable runtime state.
- `presentation/reveal_screen.dart`: hold-to-reveal disc (press shows, release hides, next action unlocks after one hold and release) and handoff to discussion. `widgets/secret_disc.dart` holds the secrecy rules.
- `presentation/discussion_screen.dart`: turn advancement, timer disc with pause/resume, confirmed reveal-word action. "Next speaker" is the yellow button on purpose: starting the vote cannot be undone.
- `presentation/voting_screen.dart`: private ballot, then the vote count (`AppDurations.tally`). Each voter gets a freshly keyed subtree so no highlight or scroll position leaks the previous vote.
- `presentation/round_end_screen.dart`: last chance guess, then the verdict and scores.

## CONVENTIONS
- Business rules live in `GameProvider`; screens keep only ephemeral UI state.
- `Random` and `CategoriesRepository` stay injectable for tests; production defaults live in the provider factory.
- Seen-word reuse is session-aware via `_seenWords`; preserve that behavior when changing selection logic.
- Gameplay screens use `ConfirmQuitScope` instead of bespoke back handling.
- Timer starts only when reveal transitions into discussion. It counts to a wall-clock deadline (`package:clock`), so time spent with the phone locked still counts. Do not go back to decrementing per tick.
- The secret word must not be in the widget tree while `GameState.awaitingImposterGuess` is true.
- `gameProvider` must stay non-autoDispose: `startGame()` is async and the setup screen holds it via `ref.read`. `_isDisposed` and `_isStarting` guard the dispose race and double starts.
- Route guards are phase-aware: `/reveal`, `/discussion` and `/round-end` redirect to the route for the current `GamePhase` (`_routeForPhase`), or to setup when there are no players. `/voting` redirects to `/discussion` outside the voting phase.
- Voting: players vote in order and cannot vote for themselves. A tie triggers a re-vote; the third tie means imposters win. The imposter word guess runs only when crew wins and `imposterCount == 1` (`GameState.isSecretWord`: ignores case, spacing and punctuation), stored in `GameState.imposterGuess`.
- With several imposters, catching one in the vote is a crew win. This is intentional for single-round play.
- Discussion starts at a random player selected with injected `Random`, then cycles in entry order. Reveal order remains entry order.
- `GameState` stores session scores by player name and `roundsPlayed`. A crew win gives each crew member 1 point. An imposter win gives each imposter 2 points. A correct single-imposter guess adjusts that imposter to 3 total points and removes the crew award.
- Scoring occurs once when a round first ends. Scores survive same-config and same-player restarts; `restartFull()` clears the session.

## ANTI-PATTERNS
- Do not auto-end the game at timer 0; discussion continues with `remainingSeconds == 0`.
- Do not make `GameState` mutable or bypass `copyWith`.
- Do not show the next-player action before the reveal disc has been shown and re-hidden.
- Do not replace provider-owned phase changes with direct route jumps alone; route changes should reflect provider state.
- Avoid expanding silent failure paths; `KeepAwake` fails open, but new gameplay logic should surface errors explicitly when possible.

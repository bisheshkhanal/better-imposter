# INTEGRATION TEST NOTES

Scope: local delta from the repo root `AGENTS.md`.

## OVERVIEW
`integration_test/` covers full app flows and has extra state-management setup that widget/unit tests do not need.

## WHERE TO LOOK
- `app_flow_test.dart` — pump helpers, player/category setup helpers, reveal-cycle helpers, timer path checks.
- `../test_driver/integration_test.dart` — flutter drive entrypoint used by documented command flows.
- `lib/core/router/app_router.dart` and `lib/features/game/providers/game_provider.dart` — the two stateful boundaries this suite works around.

## CONVENTIONS
- Reset the singleton `appRouter` to `AppRoutes.setup` before each full-flow test.
- ChromeDriver must match the installed Chrome version exactly. Revert any `pubspec.lock` churn after `flutter drive`.
- Reuse the existing helper style: `pumpApp`, `enterPlayerNames`, `selectFirstCategory`, `tapStartGame`, `revealAndAdvance`.
- Prefer existing widget keys for navigation and assertions; the suite is intentionally key-driven.

## ANTI-PATTERNS
- Do not remove the router reset; the singleton otherwise leaks navigation state between tests.
- Do not let tests depend on previous navigation state.
- Do not switch these flows to text-based lookup when stable keys already exist.

# TEST SUITE NOTES

Scope: local delta from the repo root `AGENTS.md`.

## OVERVIEW
`test/` holds widget tests plus unit tests that mostly mirror feature boundaries under `lib/`.

## WHERE TO LOOK
- `test/widget/`: screen-level widget tests and route smoke coverage.
- `test/unit/features/categories/`: asset/schema/repository tests.
- `test/unit/features/game/providers/`: timer, phase, and fairness logic.
- `test/unit/features/setup/`: option and validation rules.
- `test/widget_test.dart`: minimal app-pumps smoke test.

## CONVENTIONS
- File names end in `_test.dart`.
- Widget tests usually build local wrappers like `_buildTestApp(...)` with production theme and provider scope.
- Prefer `find.byKey(...)`; this repo has stable keys for most important UI interactions.
- Some files mix `testWidgets(...)` and plain `test(...)` in the same file, especially `test/widget/setup_screen_test.dart`.
- Route smoke tests use `buildAppRoutes(enableSetupPulseAnimation: false)` instead of a special route graph.
- Reveal tests hold the disc with `tester.startGesture(...)` and release with `gesture.up()`; a plain `tester.tap` is a zero-length hold.
- Gotchas: double-tap tests need `tap`, `pump()`, `tap`. Widgets below the 800x600 test viewport need `ensureVisible` or a scroll before tapping. `PackageInfo.setMockInitialValues` is cached statically, so version-failure paths need their own file.

- `layout_stress_test.dart` pumps every screen at nine size and text-scale combinations with ten long names. Add new screens and states to its map.
- `reveal_secrecy_test.dart` compares crew and imposter screens block by block, plus their haptics. If it fails, the reveal leaks the role; do not raise the threshold.

## ANTI-PATTERNS
- Do not assume `test/widget/` means widget-only helpers; read the whole file before editing.
- Do not replace stable key assertions with brittle text-only checks when keys already exist.
- Do not add feature tests at the repo root when a mirrored feature path already exists under `test/unit/features/`.

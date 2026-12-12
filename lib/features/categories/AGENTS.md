# CATEGORIES FEATURE NOTES

Scope: local delta from the repo root `AGENTS.md`.

## OVERVIEW
`lib/features/categories/` owns dataset loading, schema validation, and random word selection from the bundled JSON assets.

## WHERE TO LOOK
- `data/categories_repository.dart` — asset path contract, parsing, global uniqueness validation, and random selection.
- `models/category.dart` — category JSON contract.
- `models/word_entry.dart` — word + single-hint contract.
- `test/unit/features/categories/` — the authoritative checks for schema quality and dataset constraints.

## CONVENTIONS
- Asset filenames map directly to ids: `assets/words/<id>.json`.
- `Category.id` must match the requested asset id exactly.
- Errors should stay descriptive; repository methods currently wrap malformed or missing asset problems with category-specific context.
- Word normalization for uniqueness is trimmed lowercase.

## ANTI-PATTERNS
- Do not add duplicate category ids or duplicate words across the full corpus.
- Do not relax the `WordEntry` hint contract; tests require one non-empty string.
- Do not return null-like sentinel values for empty category selection; current contract throws `ArgumentError`.
- Do not bypass repository tests when changing parsing or selection semantics.

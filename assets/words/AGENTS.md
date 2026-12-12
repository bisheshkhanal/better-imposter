# WORD DATASET NOTES

Scope: local delta from the repo root `AGENTS.md`.

## OVERVIEW
`assets/words/` is the shipped offline corpus. Each file is one category and is validated by repository + model tests.

## WHERE TO LOOK
- `*.json` here — one snake_case file per category id.
- `lib/features/categories/data/categories_repository.dart` — loader and dataset-wide validation.
- `test/unit/features/categories/data/categories_repository_test.dart` — count, uniqueness, and placeholder-content checks.
- `test/unit/features/categories/models/category_word_models_test.dart` — JSON shape and single-hint checks.

## CONVENTIONS
- Filename basename must equal JSON `id`.
- Each file needs `displayName` and `words`.
- Every word entry must have one non-empty, lowercase, single-word `hint` with no whitespace.
- Each category must contain at least 30 words.
- A hint should be a second- or third-order association that helps the imposter bluff.
- A hint must not contain the word or a word part, using a case-insensitive substring check.

## ANTI-PATTERNS
- Do not add placeholder stems, numbered template content, or duplicate words.
- Do not add empty strings, hints containing whitespace, duplicate hints within a category, or malformed JSON.
- Do not change category ids in data without updating setup metadata and repository manifests.

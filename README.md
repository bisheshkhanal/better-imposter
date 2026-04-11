# BetterImposter

A free, offline word deduction party game. Everyone gets a secret word, except one player: the imposter. Describe your word, spot who doesn't belong, and vote them out before time runs out.

Think "Among Us" meets "Heads Up," no internet required.

## Gameplay

1. Pick a category (25 bundled, 30+ words each)
2. Add your players and start the round
3. Everyone sees a secret word on their turn, except the imposter, who sees nothing
4. Players take turns giving short descriptions or hints
5. Discuss who seemed off, then vote
6. Catch the imposter to win. Miss, and the imposter walks.

## Tech Stack

- **Flutter 3.24+** (Dart 3.5+) for iOS, Android, and web
- **Riverpod** (StateNotifier) for state management
- **GoRouter** for navigation
- **25 word categories** shipped as JSON in `assets/words/`
- **No backend.** Fully offline, no accounts, no tracking.

## Quick Start

```bash
flutter pub get
flutter run
```

## Commands

```bash
flutter pub get                        # install dependencies
flutter analyze                        # static analysis
flutter test                           # run unit and widget tests
flutter test test/widget/              # widget tests only
flutter test test/unit/                # unit tests only
flutter build web --release            # production web build
```

Integration tests run via ChromeDriver:

```bash
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/app_flow_test.dart \
  -d chrome
```

## Project Structure

```
lib/
  main.dart              # app entry point
  app.dart               # MaterialApp + ProviderScope
  core/
    router/              # GoRouter config, route constants
    theme/               # app theme
    widgets/             # shared widgets (ConfirmQuitScope, etc.)
  features/
    setup/               # player entry, category selection, GameConfig
    game/                # reveal, discussion, voting, round-end screens
    categories/          # JSON parsing, word selection, repository
    how_to_play/         # rules screen
    settings/            # links, support, donation
assets/words/            # 25 category JSON files
test/                    # widget and unit tests
integration_test/        # end-to-end app flow tests
```

## Setup & Deployment

Full setup instructions (environment requirements, ChromeDriver config, Vercel deployment) are in [SETUP.md](SETUP.md).

## License

Private project. Not published to pub.dev.

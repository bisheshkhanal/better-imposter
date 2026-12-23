# Better Imposter

A pass-and-play word game for 3 to 10 people sharing one phone. Everyone reads the secret word in private, except the imposter, who only learns that they are the imposter and (optionally) gets one hint word. Talk it through, vote, and see whether the crew caught them.

Play it at https://betterimposter.vercel.app. The phone apps run fully offline. The web version needs a connection to load. Neither has accounts, ads or tracking.

## How a round goes

1. Add players, pick word categories (25, with 30 words each) and set the rules.
2. Pass the phone. Each player presses and holds their disc to read their role.
3. Discuss. A random player speaks first; the optional timer never ends the round on its own.
4. Everyone votes in turn. Ties force a re-vote, and a third tie hands the win to the imposters.
5. If a lone imposter is caught, they get one guess at the word to steal the win.
6. Points carry across rounds: crew win +1 each crew member, imposter win +2 each imposter, a stolen win +3.

## Design

The look is called Off-Centre: flat poster colours and concentric rings. Rings that line up mean crew, rings that slip mean imposter. Dark screens are private and bright ones are for the whole table, so everyone can tell when not to look. Each player gets a disc with its own pattern.

## Stack

Flutter (iOS, Android, web), Riverpod for state, GoRouter for navigation. Word lists live in `assets/words/*.json`, one hint per word. Fonts are bundled (Bowlby One, Atkinson Hyperlegible) so nothing loads at runtime.

## Commands

```bash
flutter pub get
flutter analyze
flutter test                                   # unit and widget tests
flutter test tool/screenshots/screens_test.dart  # design screenshots in build/screenshots/
tool/deploy_web.sh --prod                      # clean build, test, deploy to Vercel
```

Integration tests need ChromeDriver on port 4444:

```bash
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_flow_test.dart -d chrome
```

## Layout

```
lib/core/        router, colour fields and type, painted art, shared widgets, app links
lib/features/    setup, game (reveal, discussion, voting, verdict), categories, how_to_play, settings
assets/          word files, fonts, brand images
web/             host page, manifest, /privacy and /terms pages
tool/            deploy script, screenshot harness, icon and link preview renderer
```

Contributor notes for each area are in the `AGENTS.md` files.

## License

All rights reserved. Font licences are in `assets/fonts/*/OFL.txt`.

import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';
import 'package:better_imposter/core/widgets/not_found_screen.dart';
import 'package:better_imposter/features/categories/data/categories_repository.dart';
import 'package:better_imposter/features/categories/models/word_entry.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/game/presentation/discussion_screen.dart';
import 'package:better_imposter/features/game/presentation/reveal_screen.dart';
import 'package:better_imposter/features/game/presentation/round_end_screen.dart';
import 'package:better_imposter/features/game/presentation/voting_screen.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/how_to_play/presentation/how_to_play_screen.dart';
import 'package:better_imposter/features/settings/presentation/settings_screen.dart';
import 'package:better_imposter/features/setup/models/game_config.dart';
import 'package:better_imposter/features/setup/presentation/setup_screen.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Ten players, most with 30-character names, one of them a single word.
const List<String> _names = <String>[
  'Bartholomew Featherstonehaughs',
  'Maximiliana-Konstantina Papado',
  'Wolfeschlegelsteinhausenberger',
  'Jo',
  'Anne-Marie Delacroix-Beaumont',
  'Priya',
  'Christopher Montgomery-Wallace',
  'Lena',
  'Alexandrina Victoria Hannover',
  'Tomas',
];
const WordEntry _word =
    WordEntry(word: 'Neuschwanstein Castle', hint: 'fairytale');

GameState _state(
  GamePhase phase, {
  int player = 0,
  int seconds = 94,
  bool timer = true,
  int voteRound = 1,
  Winner? winner,
  String? guess,
  Set<int> imposters = const <int>{1},
}) {
  return GameState(
    config: GameConfig(
      playerNames: _names,
      selectedCategoryIds: const <String>['animals'],
      customWords: const <String>[],
      imposterCount: imposters.length,
      hintEnabled: true,
      timerEnabled: timer,
      timerSeconds: 180,
    ),
    players: <Player>[
      for (int i = 0; i < _names.length; i++)
        Player(
          id: 'p$i',
          name: _names[i],
          isImposter: imposters.contains(i),
          assignedWord: imposters.contains(i) ? null : _word,
        ),
    ],
    secretWord: _word,
    currentPlayerIndex: player,
    phase: phase,
    currentTurnIndex: player,
    firstTurnIndex: player,
    remainingSeconds: seconds,
    currentVoterIndex: player,
    voteRound: voteRound,
    votes: phase == GamePhase.ended || player == 9
        ? <String, String>{
            for (int i = 0; i < (phase == GamePhase.ended ? 10 : 9); i++)
              'p$i': 'p${(i + 1) % 10}',
          }
        : const <String, String>{},
    winner: winner,
    winReason:
        winner == null ? null : 'Tie after 3 rounds - imposters win by default',
    imposterGuess: guess,
    sessionScores: phase == GamePhase.ended
        ? <String, int>{for (final String n in _names) n: n.length}
        : const <String, int>{},
    roundsPlayed: 12,
  );
}

class _SeededGame extends GameProvider {
  _SeededGame(GameState seed)
      : super(categoriesRepository: CategoriesRepository()) {
    state = seed;
  }
}

typedef _Act = Future<void> Function(WidgetTester tester);

Future<void> _hold(WidgetTester t) async {
  await t.ensureVisible(find.byKey(const Key('reveal.tapCard')));
  await t.startGesture(t.getCenter(find.byKey(const Key('reveal.tapCard'))));
}

Future<void> _holdAndRelease(WidgetTester t) async {
  await t.ensureVisible(find.byKey(const Key('reveal.tapCard')));
  final TestGesture g = await t
      .startGesture(t.getCenter(find.byKey(const Key('reveal.tapCard'))));
  await t.pumpAndSettle();
  await g.up();
}

Future<void> _castLastVote(WidgetTester t) async {
  final Finder card = find.byKey(const Key('voting.playerCard.p0'));
  await t.ensureVisible(card);
  await t.tap(card);
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('voting.submitVote')));
  // Through the count, stopping short of the jump to the verdict.
  for (int i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 500));
  }
}

Future<void> _guessWrong(WidgetTester t) async {
  await t.enterText(find.byKey(const Key('imposterGuess.input')), 'x');
  await t.ensureVisible(find.byKey(const Key('imposterGuess.submit')));
  await t.tap(find.byKey(const Key('imposterGuess.submit')));
}

void main() {
  setUpAll(() {
    // ignore: invalid_use_of_visible_for_testing_member
    PackageInfo.setMockInitialValues(
      appName: 'Better Imposter',
      packageName: 'app.betterimposter',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
      installerStore: '',
    );
  });

  const List<(String, Size, double)> frames = <(String, Size, double)>[
    ('320x568', Size(320, 568), 1),
    ('320x568 at 1.3', Size(320, 568), 1.3),
    ('390x844', Size(390, 844), 1),
    ('390x844 at 1.3', Size(390, 844), 1.3),
    ('390x844 at 2.0', Size(390, 844), 2),
    ('landscape 844x390', Size(844, 390), 1),
    ('landscape 568x320', Size(568, 320), 1),
    ('web 1280x800', Size(1280, 800), 1),
    ('web 1280x800 at 2.0', Size(1280, 800), 2),
  ];

  final Map<String, (Widget, GameState?, _Act?)> screens =
      <String, (Widget, GameState?, _Act?)>{
    'setup': (const SetupScreen(enablePulseAnimation: false), null, null),
    'reveal hidden': (
      const RevealScreen(),
      _state(GamePhase.reveal, player: 2),
      null
    ),
    'reveal crew': (const RevealScreen(), _state(GamePhase.reveal), _hold),
    'reveal imposter': (
      const RevealScreen(),
      _state(GamePhase.reveal, player: 1),
      _hold
    ),
    'reveal read': (
      const RevealScreen(),
      _state(GamePhase.reveal),
      _holdAndRelease
    ),
    'discussion': (
      const DiscussionScreen(),
      _state(GamePhase.discussion),
      null
    ),
    'discussion at zero': (
      const DiscussionScreen(),
      _state(GamePhase.discussion, seconds: 0),
      null
    ),
    'discussion without timer': (
      const DiscussionScreen(),
      _state(GamePhase.discussion, timer: false),
      null
    ),
    'voting on a tie': (
      const VotingScreen(),
      _state(GamePhase.voting, voteRound: 3),
      null
    ),
    'tally': (
      const VotingScreen(),
      _state(GamePhase.voting, player: 9, voteRound: 3),
      _castLastVote
    ),
    'last chance': (
      const RoundEndScreen(),
      _state(GamePhase.ended, winner: Winner.crew),
      null
    ),
    'guess result': (
      const RoundEndScreen(),
      _state(GamePhase.ended, winner: Winner.crew),
      _guessWrong
    ),
    'verdict': (
      const RoundEndScreen(),
      _state(
        GamePhase.ended,
        winner: Winner.imposter,
        imposters: const <int>{0, 1, 2, 4, 6, 8},
      ),
      null
    ),
    'quit dialog': (
      const DiscussionScreen(),
      _state(GamePhase.discussion),
      (WidgetTester t) async {
        showConfirmQuitDialog(t.element(find.byType(Scaffold)));
        await t.pump();
      }
    ),
    'how to play': (const HowToPlayScreen(), null, null),
    'settings': (const SettingsScreen(), null, null),
    'not found': (const NotFoundScreen(), null, null),
  };

  for (final (String frame, Size size, double scale) in frames) {
    for (final MapEntry<String, (Widget, GameState?, _Act?)> entry
        in screens.entries) {
      testWidgets('${entry.key} fits $frame', (WidgetTester tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final (Widget screen, GameState? game, _Act? act) = entry.value;

        final ProviderContainer container = ProviderContainer(
          overrides: <Override>[
            gameProvider
                .overrideWith((_) => _SeededGame(game ?? GameState.initial())),
          ],
        );
        addTearDown(container.dispose);
        final SetupNotifier setup = container.read(setupProvider.notifier);
        for (int i = 3; i < _names.length; i++) {
          setup.addPlayer();
        }
        for (int i = 0; i < _names.length; i++) {
          setup.updatePlayerName(i, _names[i]);
        }
        setup
          ..setImposterCount(9)
          ..setTimerEnabled(true);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.offCentre,
              builder: (BuildContext context, Widget? child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: screen,
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (act != null) {
          await act(tester);
          if (entry.key != 'tally') await tester.pumpAndSettle();
        }
        // Overflow is reported as an exception.
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}

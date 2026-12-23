// Screenshot harness for design review.
//
// Lives outside test/ so a plain `flutter test` does not run it. Run with:
//
//   flutter test tool/screenshots/screens_test.dart
//
// PNGs land in build/screenshots/<name>.png. Real bundled fonts are loaded
// (flutter_test would otherwise render every glyph with the Ahem box font).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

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

const Size _phone = Size(390, 844);
const Size _smallPhone = Size(320, 568);
const Size _landscape = Size(844, 390);
const Size _web = Size(1280, 800);

const List<String> _names = <String>['Maya', 'Jonas', 'Priya', 'Tomas', 'Lena'];
const List<String> _longNames = <String>[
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
const WordEntry _word = WordEntry(word: 'Elephant', hint: 'trunk');

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future<ByteData>.value(
        ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync()),
      ));
    }
    await loader.load();
  }

  // Weights are resolved from each font file's own metadata.
  await load('BowlbyOne', <String>['bowlby_one/BowlbyOne-Regular.ttf']);
  await load('AtkinsonHyperlegible', <String>[
    'atkinson_hyperlegible/AtkinsonHyperlegible-Regular.ttf',
    'atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf',
  ]);
  // flutter_test does not load the Material icon font by itself.
  // Walk up from the test runner binary to the Flutter SDK cache.
  Directory dir = File(Platform.resolvedExecutable).parent;
  File icons = File('');
  for (int i = 0; i < 8; i++) {
    final candidate =
        File('${dir.path}/artifacts/material_fonts/MaterialIcons-Regular.otf');
    final inCache = File(
        '${dir.path}/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (candidate.existsSync()) icons = candidate;
    if (inCache.existsSync()) icons = inCache;
    dir = dir.parent;
  }
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(
          ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
}

List<Player> _players(List<String> names, Set<int> imposters) => <Player>[
      for (int i = 0; i < names.length; i++)
        Player(
          id: 'p$i',
          name: names[i],
          isImposter: imposters.contains(i),
          assignedWord: imposters.contains(i) ? null : _word,
        ),
    ];

GameConfig _config(List<String> names, int imposters, bool timer) => GameConfig(
      playerNames: names,
      selectedCategoryIds: const <String>['animals'],
      customWords: const <String>[],
      imposterCount: imposters,
      hintEnabled: true,
      timerEnabled: timer,
      timerSeconds: 180,
    );

GameState _state({
  required GamePhase phase,
  int currentPlayerIndex = 0,
  int currentTurnIndex = 0,
  int firstTurnIndex = 0,
  int remainingSeconds = 94,
  bool isTimerPaused = false,
  int voteRound = 1,
  Map<String, String> votes = const <String, String>{},
  int currentVoterIndex = 0,
  Winner? winner,
  String? winReason,
  String? imposterGuess,
  Map<String, int> scores = const <String, int>{},
  int roundsPlayed = 0,
  List<String> names = _names,
  Set<int> imposters = const <int>{1},
  bool timer = true,
}) {
  return GameState(
    config: _config(names, imposters.length, timer),
    players: _players(names, imposters),
    secretWord: _word,
    currentPlayerIndex: currentPlayerIndex,
    phase: phase,
    currentTurnIndex: currentTurnIndex,
    firstTurnIndex: firstTurnIndex,
    remainingSeconds: remainingSeconds,
    isTimerPaused: isTimerPaused,
    votes: votes,
    voteRound: voteRound,
    currentVoterIndex: currentVoterIndex,
    winner: winner,
    winReason: winReason,
    imposterGuess: imposterGuess,
    sessionScores: scores,
    roundsPlayed: roundsPlayed,
  );
}

/// A [GameProvider] that starts in a fixed state.
class _SeededGame extends GameProvider {
  _SeededGame(GameState seed)
      : super(categoriesRepository: CategoriesRepository()) {
    state = seed;
  }
}

class _Shot {
  _Shot(this.name, this.screen,
      {this.game,
      this.size = _phone,
      this.setup,
      this.act,
      this.textScale = 1,
      this.settle = true});

  final String name;
  final Widget screen;
  final GameState? game;
  final Size size;
  final void Function(SetupNotifier)? setup;

  final double textScale;

  /// False when [act] stops an animation midway.
  final bool settle;

  /// Interaction after the first settle, e.g. pressing the reveal card.
  final Future<void> Function(WidgetTester)? act;
}

Future<void> _shoot(WidgetTester tester, _Shot shot) async {
  tester.view.physicalSize = shot.size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(overrides: [
    gameProvider.overrideWith(
      (ref) => _SeededGame(shot.game ?? GameState.initial()),
    ),
  ]);
  addTearDown(container.dispose);
  if (shot.setup != null) shot.setup!(container.read(setupProvider.notifier));

  final key = GlobalKey();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.offCentre,
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(shot.textScale)),
            child: child!,
          ),
          home: shot.screen,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (shot.act != null) {
    await shot.act!(tester);
    if (shot.settle) await tester.pumpAndSettle();
  }

  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  await tester.runAsync(() async {
    final ui.Image image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/screenshots/${shot.name}.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
  });
  // Unmount so timers and wakelock calls are disposed before the next shot.
  await tester.pumpWidget(const SizedBox());
}

void _fivePlayers(SetupNotifier n) {
  n.addPlayer();
  n.addPlayer();
  for (int i = 0; i < _names.length; i++) {
    n.updatePlayerName(i, _names[i]);
  }
  n.toggleCategory('animals');
  n.toggleCategory('foods_drinks');
  n.toggleCategory('movies_tv');
  n.setTimerEnabled(true);
}

void _tenLongNames(SetupNotifier n) {
  for (int i = 3; i < _longNames.length; i++) {
    n.addPlayer();
  }
  for (int i = 0; i < _longNames.length; i++) {
    n.updatePlayerName(i, _longNames[i]);
  }
  n.toggleAllCategories();
  n.setImposterCount(4);
}

/// Casts the last vote, then stops [at] into the count.
Future<void> Function(WidgetTester) _castLast(Duration at) =>
    (WidgetTester t) async {
      await t.tap(find.byKey(const Key('voting.playerCard.p1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('voting.submitVote')));
      await t.pump();
      await t.pump(at);
      await t.pump();
    };

const Map<String, String> _firstFourVotes = <String, String>{
  'p0': 'p1',
  'p1': 'p3',
  'p2': 'p1',
  'p3': 'p0',
};

Future<void> _hold(WidgetTester tester) async {
  await tester.startGesture(
    tester.getCenter(find.byKey(const Key('reveal.tapCard'))),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
    // ignore: invalid_use_of_visible_for_testing_member
    PackageInfo.setMockInitialValues(
      appName: 'Better Imposter',
      packageName: 'app.betterimposter',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
      installerStore: '',
    );
    // Wakelock and haptics go through platform channels that are unmocked.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            SystemChannels.platform, (call) async => null);
  });

  final shots = <_Shot>[
    _Shot('setup', const SetupScreen(enablePulseAnimation: false),
        setup: _fivePlayers),
    _Shot('setup_words', const SetupScreen(enablePulseAnimation: false),
        setup: _fivePlayers, act: (t) async {
      await t.drag(
          find.byType(SingleChildScrollView).first, const Offset(0, -640));
    }),
    _Shot('setup_rules', const SetupScreen(enablePulseAnimation: false),
        setup: _fivePlayers, act: (t) async {
      await t.drag(
          find.byType(SingleChildScrollView).first, const Offset(0, -3000));
    }),
    _Shot('setup_rules_320', const SetupScreen(enablePulseAnimation: false),
        setup: _fivePlayers, size: _smallPhone, act: (t) async {
      await t.drag(
          find.byType(SingleChildScrollView).first, const Offset(0, -3000));
    }),
    _Shot('setup_320', const SetupScreen(enablePulseAnimation: false),
        setup: _fivePlayers, size: _smallPhone),
    _Shot('setup_web', const SetupScreen(enablePulseAnimation: false),
        setup: _fivePlayers, size: _web),
    _Shot('reveal_hidden', const RevealScreen(),
        game: _state(phase: GamePhase.reveal, currentPlayerIndex: 2)),
    _Shot('reveal_held_crew', const RevealScreen(),
        game: _state(phase: GamePhase.reveal, currentPlayerIndex: 2),
        act: _hold),
    _Shot('reveal_held_imposter', const RevealScreen(),
        game: _state(phase: GamePhase.reveal, currentPlayerIndex: 1),
        act: _hold),
    _Shot('reveal_held_imposter_320', const RevealScreen(),
        game: _state(phase: GamePhase.reveal, currentPlayerIndex: 1),
        size: _smallPhone,
        act: _hold),
    _Shot('reveal_next_available', const RevealScreen(),
        game: _state(phase: GamePhase.reveal, currentPlayerIndex: 2),
        act: (WidgetTester t) async {
      final g = await t
          .startGesture(t.getCenter(find.byKey(const Key('reveal.tapCard'))));
      await t.pumpAndSettle();
      await g.up();
    }),
    _Shot('discussion', const DiscussionScreen(),
        game: _state(
            phase: GamePhase.discussion,
            currentTurnIndex: 2,
            firstTurnIndex: 2)),
    _Shot('discussion_under_30', const DiscussionScreen(),
        game: _state(
            phase: GamePhase.discussion,
            currentTurnIndex: 2,
            firstTurnIndex: 2,
            remainingSeconds: 19)),
    _Shot('discussion_at_0', const DiscussionScreen(),
        game: _state(
            phase: GamePhase.discussion,
            currentTurnIndex: 2,
            firstTurnIndex: 2,
            remainingSeconds: 0)),
    _Shot('discussion_320', const DiscussionScreen(),
        size: _smallPhone,
        game: _state(
            phase: GamePhase.discussion,
            currentTurnIndex: 2,
            firstTurnIndex: 2,
            remainingSeconds: 19)),
    _Shot('voting', const VotingScreen(),
        game: _state(phase: GamePhase.voting, currentVoterIndex: 1)),
    _Shot('voting_selection', const VotingScreen(),
        game: _state(phase: GamePhase.voting, currentVoterIndex: 1),
        act: (t) async {
      await t.tap(find.byKey(const Key('voting.playerCard.p2')));
    }),
    _Shot('voting_tie', const VotingScreen(),
        game: _state(
            phase: GamePhase.voting, currentVoterIndex: 0, voteRound: 2)),
    _Shot('voting_320', const VotingScreen(),
        size: _smallPhone,
        game: _state(phase: GamePhase.voting, currentVoterIndex: 1)),
    _Shot('round_end', const RoundEndScreen(),
        game: _state(
          phase: GamePhase.ended,
          winner: Winner.imposter,
          winReason: 'Imposter escaped detection!',
          votes: const <String, String>{
            'p0': 'p3',
            'p1': 'p0',
            'p2': 'p3',
            'p3': 'p0',
            'p4': 'p3',
          },
          scores: const <String, int>{
            'Maya': 3,
            'Priya': 2,
            'Tomas': 3,
            'Lena': 3,
            'Jonas': 6,
          },
          roundsPlayed: 3,
        )),
    _Shot('round_end_crew', const RoundEndScreen(),
        game: _state(
          phase: GamePhase.ended,
          winner: Winner.crew,
          winReason: 'Crew identified the imposter!',
          imposterGuess: 'banana',
          votes: const <String, String>{
            'p0': 'p1',
            'p1': 'p2',
            'p2': 'p1',
            'p3': 'p1',
            'p4': 'p1',
          },
          scores: const <String, int>{
            'Maya': 3,
            'Priya': 2,
            'Tomas': 3,
            'Lena': 3,
            'Jonas': 1,
          },
          roundsPlayed: 3,
        )),
    _Shot('last_chance', const RoundEndScreen(),
        game: _state(
          phase: GamePhase.ended,
          winner: Winner.crew,
          winReason: 'Crew identified the imposter!',
          roundsPlayed: 3,
        )),
    _Shot('round_end_320', const RoundEndScreen(),
        size: _smallPhone,
        game: _state(
          phase: GamePhase.ended,
          winner: Winner.imposter,
          winReason: 'Imposter escaped detection!',
          roundsPlayed: 3,
          scores: const <String, int>{'Maya': 3, 'Jonas': 2},
        )),
    _Shot('quit_dialog', const DiscussionScreen(),
        game: _state(phase: GamePhase.discussion, currentTurnIndex: 2),
        act: (t) async {
      showConfirmQuitDialog(t.element(find.byType(Scaffold)));
      await t.pump();
    }),
    _Shot('voting_count', const VotingScreen(),
        settle: false,
        game: _state(
            phase: GamePhase.voting,
            currentVoterIndex: 4,
            votes: _firstFourVotes),
        act: _castLast(const Duration(milliseconds: 1000))),
    _Shot('voting_result', const VotingScreen(),
        settle: false,
        game: _state(
            phase: GamePhase.voting,
            currentVoterIndex: 4,
            votes: _firstFourVotes),
        act: _castLast(const Duration(milliseconds: 2800))),
    for (final bool right in <bool>[true, false])
      _Shot('guess_${right ? 'right' : 'wrong'}', const RoundEndScreen(),
          game: _state(
            phase: GamePhase.ended,
            winner: Winner.crew,
            winReason: 'Crew identified the imposter!',
            roundsPlayed: 3,
          ), act: (t) async {
        await t.enterText(find.byKey(const Key('imposterGuess.input')),
            right ? 'elephant' : 'hippo');
        await t.tap(find.byKey(const Key('imposterGuess.submit')));
      }),
    _Shot('discussion_no_timer', const DiscussionScreen(),
        game: _state(
            phase: GamePhase.discussion,
            timer: false,
            currentTurnIndex: 0,
            firstTurnIndex: 0)),
    _Shot('round_end_three_imposters', const RoundEndScreen(),
        game: _state(
          phase: GamePhase.ended,
          imposters: const <int>{0, 2, 4},
          winner: Winner.imposter,
          winReason: 'Tie after 3 rounds - imposters win by default',
          votes: const <String, String>{
            'p0': 'p1',
            'p1': 'p2',
            'p2': 'p1',
            'p3': 'p2',
          },
          scores: const <String, int>{'Maya': 2, 'Priya': 2, 'Lena': 2},
          roundsPlayed: 1,
        )),
    _Shot('not_found', const NotFoundScreen()),
    // Stress: landscape, large text, ten long names.
    _Shot('reveal_landscape', const RevealScreen(),
        size: _landscape,
        game: _state(phase: GamePhase.reveal, currentPlayerIndex: 1),
        act: _hold),
    _Shot('discussion_landscape', const DiscussionScreen(),
        size: _landscape,
        game: _state(phase: GamePhase.discussion, currentTurnIndex: 2)),
    _Shot('reveal_text2', const RevealScreen(),
        textScale: 2,
        game: _state(phase: GamePhase.reveal, currentPlayerIndex: 1),
        act: _hold),
    _Shot('setup_text2', const SetupScreen(enablePulseAnimation: false),
        textScale: 2, setup: _fivePlayers),
    _Shot('setup_ten_long', const SetupScreen(enablePulseAnimation: false),
        setup: _tenLongNames, act: (t) async {
      await t.drag(
          find.byType(SingleChildScrollView).first, const Offset(0, -330));
    }),
    _Shot('reveal_ten_long_320', const RevealScreen(),
        size: _smallPhone,
        game: _state(
            phase: GamePhase.reveal, names: _longNames, currentPlayerIndex: 2)),
    _Shot('discussion_ten_long', const DiscussionScreen(),
        game: _state(
            phase: GamePhase.discussion,
            names: _longNames,
            currentTurnIndex: 0)),
    _Shot('voting_ten_long', const VotingScreen(),
        game: _state(
            phase: GamePhase.voting, names: _longNames, currentVoterIndex: 3)),
    _Shot('voting_web', const VotingScreen(),
        size: _web,
        game: _state(phase: GamePhase.voting, currentVoterIndex: 1)),
    _Shot('round_end_web', const RoundEndScreen(),
        size: _web,
        game: _state(
          phase: GamePhase.ended,
          winner: Winner.imposter,
          winReason: 'Imposter escaped detection!',
          roundsPlayed: 3,
          scores: const <String, int>{'Maya': 3, 'Jonas': 2},
        )),
    _Shot('how_to_play', const HowToPlayScreen()),
    _Shot('how_to_play_full', const HowToPlayScreen(),
        size: const Size(390, 2700)),
    _Shot('settings', const SettingsScreen()),
  ];

  for (final shot in shots) {
    testWidgets('screenshot ${shot.name}', (WidgetTester tester) async {
      await _shoot(tester, shot);
    });
  }
}

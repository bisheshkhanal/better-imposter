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
const Size _web = Size(1280, 800);

const List<String> _names = <String>['Maya', 'Jonas', 'Priya', 'Tomas', 'Lena'];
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
  await load('BarlowCondensed', <String>[
    'barlow_condensed/BarlowCondensed-Bold.ttf',
    'barlow_condensed/BarlowCondensed-ExtraBold.ttf',
    'barlow_condensed/BarlowCondensed-Black.ttf',
  ]);
  await load('Barlow', <String>[
    'barlow/Barlow-Regular.ttf',
    'barlow/Barlow-Medium.ttf',
    'barlow/Barlow-SemiBold.ttf',
  ]);
  await load('IBMPlexMono', <String>[
    'ibm_plex_mono/IBMPlexMono-Regular.ttf',
    'ibm_plex_mono/IBMPlexMono-Medium.ttf',
    'ibm_plex_mono/IBMPlexMono-SemiBold.ttf',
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

List<Player> _players({int imposterIndex = 1}) => <Player>[
      for (int i = 0; i < _names.length; i++)
        Player(
          id: 'p$i',
          name: _names[i],
          isImposter: i == imposterIndex,
          assignedWord: i == imposterIndex ? null : _word,
        ),
    ];

GameConfig _config() => GameConfig(
      playerNames: _names,
      selectedCategoryIds: const <String>['animals'],
      customWords: const <String>[],
      imposterCount: 1,
      hintEnabled: true,
      timerEnabled: true,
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
}) {
  return GameState(
    config: _config(),
    players: _players(),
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
      {this.game, this.size = _phone, this.setup, this.act});

  final String name;
  final Widget screen;
  final GameState? game;
  final Size size;
  final void Function(SetupNotifier)? setup;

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
          theme: AppTheme.caseFile,
          home: shot.screen,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (shot.act != null) {
    await shot.act!(tester);
    await tester.pumpAndSettle();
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

void _fiveSuspects(SetupNotifier n) {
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
        setup: _fiveSuspects),
    _Shot('setup_files', const SetupScreen(enablePulseAnimation: false),
        setup: _fiveSuspects, act: (t) async {
      await t.drag(
          find.byType(SingleChildScrollView).first, const Offset(0, -640));
    }),
    _Shot('setup_rules', const SetupScreen(enablePulseAnimation: false),
        setup: _fiveSuspects, act: (t) async {
      await t.drag(
          find.byType(SingleChildScrollView).first, const Offset(0, -3000));
    }),
    _Shot('setup_rules_320', const SetupScreen(enablePulseAnimation: false),
        setup: _fiveSuspects, size: _smallPhone, act: (t) async {
      await t.drag(
          find.byType(SingleChildScrollView).first, const Offset(0, -3000));
    }),
    _Shot('setup_320', const SetupScreen(enablePulseAnimation: false),
        setup: _fiveSuspects, size: _smallPhone),
    _Shot('setup_web', const SetupScreen(enablePulseAnimation: false),
        setup: _fiveSuspects, size: _web),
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
          winReason: 'Imposter escaped detection',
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
          winReason: 'Crew identified the imposter',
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
          winReason: 'Crew identified the imposter',
          roundsPlayed: 3,
        )),
    _Shot('round_end_320', const RoundEndScreen(),
        size: _smallPhone,
        game: _state(
          phase: GamePhase.ended,
          winner: Winner.imposter,
          winReason: 'Imposter escaped detection',
          roundsPlayed: 3,
          scores: const <String, int>{'Maya': 3, 'Jonas': 2},
        )),
    _Shot('quit_dialog', const DiscussionScreen(),
        game: _state(phase: GamePhase.discussion, currentTurnIndex: 2),
        act: (t) async {
      showConfirmQuitDialog(t.element(find.byType(Scaffold)));
      await t.pump();
    }),
    _Shot('how_to_play', const HowToPlayScreen()),
    _Shot('settings', const SettingsScreen()),
  ];

  for (final shot in shots) {
    testWidgets('screenshot ${shot.name}', (WidgetTester tester) async {
      await _shoot(tester, shot);
    });
  }
}

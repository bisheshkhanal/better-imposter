import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/art/rings.dart';
import 'package:better_imposter/core/art/token.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/action_bar.dart';
import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';
import 'package:better_imposter/core/widgets/field_scaffold.dart';
import 'package:better_imposter/core/widgets/panel.dart';
import 'package:better_imposter/core/widgets/phase_header.dart';
import 'package:better_imposter/core/widgets/primary_button.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// End of the round: the last chance when it applies, then the verdict and
/// session scores.
class RoundEndScreen extends ConsumerStatefulWidget {
  const RoundEndScreen({super.key});

  @override
  ConsumerState<RoundEndScreen> createState() => _RoundEndScreenState();
}

class _RoundEndScreenState extends ConsumerState<RoundEndScreen> {
  final TextEditingController _guessController = TextEditingController();
  bool _showResult = false;
  bool _isCorrect = false;

  @override
  void dispose() {
    _guessController.dispose();
    super.dispose();
  }

  void _submitGuess(GameState gameState) {
    final guess = _guessController.text.trim();
    if (guess.isEmpty) return;
    final isCorrect = gameState.isSecretWord(guess);
    ref.read(gameProvider.notifier).imposterGuess(guess);
    setState(() {
      _isCorrect = isCorrect;
      _showResult = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameProvider);
    final needsGuess = gameState.awaitingImposterGuess;

    // The verdict prints the word, so it must not be built at all (not even
    // for the screen reader) until the guess is in.
    return ConfirmQuitScope(
      child: needsGuess || _showResult
          ? _LastChance(
              child: _showResult
                  ? _GuessResult(
                      correct: _isCorrect,
                      word: gameState.secretWord.word,
                      onContinue: () => setState(() => _showResult = false),
                    )
                  : _GuessForm(
                      controller: _guessController,
                      gameState: gameState,
                      onSubmit: () => _submitGuess(gameState),
                    ),
            )
          : _Verdict(gameState: gameState),
    );
  }
}

/// Who won, who it was, and the running scores.
class _Verdict extends ConsumerWidget {
  const _Verdict({required this.gameState});

  final GameState gameState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCrewWin = gameState.winner == Winner.crew;
    final AppField field = isCrewWin ? AppField.won : AppField.alarm;
    final List<int> imposterSeats = <int>[
      for (int i = 0; i < gameState.players.length; i++)
        if (gameState.players[i].isImposter) i,
    ];
    final accused = <String, int>{};
    for (final id in gameState.votes.values) {
      accused[id] = (accused[id] ?? 0) + 1;
    }
    final maxVotes = accused.values.fold<int>(0, math.max);
    final topAccused = gameState.players
        .where((player) => maxVotes > 0 && accused[player.id] == maxVotes)
        .map((player) => player.name)
        .toList();
    final accusedText =
        topAccused.isEmpty ? 'No vote recorded' : topAccused.join(', ');

    return FieldScaffold(
      field: field,
      backdrop: _Burst(slip: isCrewWin ? 0 : kSlip),
      child: Column(
        children: <Widget>[
          Expanded(
            child: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                child: ResponsiveFrame(
                  shrinkWrap: true,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpace.screen,
                        AppSpace.x1, AppSpace.screen, AppSpace.x6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        PhaseHeader('Round ${gameState.roundsPlayed}'),
                        _Headline(
                          isCrewWin ? 'CREW WINS!' : 'IMPOSTER WINS!',
                          key: const Key('roundEnd.title'),
                        ),
                        if (gameState.winReason != null) ...<Widget>[
                          const SizedBox(height: AppSpace.x2),
                          Text(
                            gameState.winReason!,
                            textAlign: TextAlign.center,
                            style: AppText.strong17,
                          ),
                        ],
                        const SizedBox(height: AppSpace.x5),
                        _Unmasked(seats: imposterSeats),
                        const SizedBox(height: AppSpace.x4),
                        _Fact(
                          label: imposterSeats.length == 1
                              ? 'The imposter'
                              : 'The imposters',
                          value: imposterSeats
                              .map((int i) => gameState.players[i].name)
                              .join(', '),
                          big: true,
                        ),
                        const SizedBox(height: AppSpace.x4),
                        _Fact(
                          label: 'The word',
                          value: gameState.secretWord.word,
                          big: true,
                        ),
                        const SizedBox(height: AppSpace.x4),
                        _Fact(
                          label: topAccused.length > 1 ? 'Tied' : 'Accused',
                          value: accusedText,
                        ),
                        if (gameState.imposterGuess != null) ...<Widget>[
                          const SizedBox(height: AppSpace.x4),
                          _Fact(
                            label: 'The imposter’s guess',
                            value:
                                '${gameState.imposterGuess} (${gameState.isSecretWord(gameState.imposterGuess!) ? 'Correct' : 'Incorrect'})',
                          ),
                        ],
                        const SizedBox(height: AppSpace.x8),
                        _Scoreboard(gameState: gameState),
                        const SizedBox(height: AppSpace.x5),
                        SecondaryButton(
                          key: const Key('roundEnd.playAgainNewCategories'),
                          label: 'Change players',
                          onPressed: () => _changePlayers(context, ref),
                        ),
                        const SizedBox(height: AppSpace.x1),
                        TextButton(
                          key: const Key('roundEnd.newGame'),
                          onPressed: () => _newGame(context, ref),
                          child: const Text('New game, scores to zero'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          ActionBar(
            child: PrimaryButton(
              key: const Key('roundEnd.primaryAction'),
              buttonKey: const Key('roundEnd.playAgainSameSetup'),
              label: 'Next round',
              onPressed: () => _restartSameSetup(context, ref),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _restartSameSetup(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(gameProvider.notifier).restartSameConfig();
      if (context.mounted) context.go(AppRoutes.reveal);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not start the next round. Check your word sources and try again.',
            ),
          ),
        );
      }
    }
  }

  void _changePlayers(BuildContext context, WidgetRef ref) {
    final names =
        ref.read(gameProvider).players.map((player) => player.name).toList();
    ref.read(gameProvider.notifier).restartSamePlayers();
    ref.read(setupProvider.notifier).resetForSamePlayers(names);
    context.go(AppRoutes.setup);
  }

  void _newGame(BuildContext context, WidgetRef ref) {
    ref.read(gameProvider.notifier).restartFull();
    ref.read(setupProvider.notifier).resetForNewGame();
    context.go(AppRoutes.setup);
  }
}

/// Background rings that burst out from behind the token: lined up for the
/// crew, out of line for the imposter.
class _Burst extends StatelessWidget {
  const _Burst({required this.slip});

  final double slip;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: AppMotion.reduced(context) ? 1 : 0, end: 1),
      duration: AppMotion.of(context, AppDurations.flip),
      curve: Curves.easeOutQuart,
      builder: (BuildContext context, double t, Widget? _) => RingBackdrop(
        center: const Alignment(0, -0.32),
        slip: slip,
        spread: t,
      ),
    );
  }
}

/// Poster headline. Breaks between words, never inside one.
class _Headline extends StatelessWidget {
  const _Headline(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: MediaQuery.withNoTextScaling(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: AppText.display.copyWith(fontSize: 66, height: 0.96),
            ),
          ),
        ),
      ),
    );
  }
}

/// The imposters' own tokens, flipping over to the imposter mark.
class _Unmasked extends StatelessWidget {
  const _Unmasked({required this.seats});

  final List<int> seats;

  @override
  Widget build(BuildContext context) {
    final double size = switch (seats.length) {
      <= 1 => 148,
      2 => 120,
      3 => 92,
      _ => 64,
    };
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpace.x3,
      runSpacing: AppSpace.x3,
      children: <Widget>[
        for (final int seat in seats)
          FlipToken(seat: seat, size: size, haptic: seat == seats.first),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, this.big = false});

  final String label;
  final String value;
  final bool big;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Column(
        children: <Widget>[
          Text(
            label,
            style: AppText.body17.copyWith(color: AppField.of(context).muted),
          ),
          const SizedBox(height: 2),
          Text(
            big ? value.toUpperCase() : value,
            textAlign: TextAlign.center,
            style: !big
                ? AppText.strong17
                : value.length <= 14
                    ? AppText.display34
                    : AppText.title24,
          ),
        ],
      ),
    );
  }
}

class _Scoreboard extends StatelessWidget {
  const _Scoreboard({required this.gameState});

  final GameState gameState;

  @override
  Widget build(BuildContext context) {
    final AppField f = AppField.of(context);
    final entries = gameState.sessionScores.entries.toList()
      ..sort((a, b) {
        final scores = b.value.compareTo(a.value);
        return scores != 0
            ? scores
            : a.key.toLowerCase().compareTo(b.key.toLowerCase());
      });
    final leaderScore = entries.isEmpty ? 0 : entries.first.value;
    final List<String> names =
        gameState.players.map((player) => player.name).toList();

    return Panel(
      key: const Key('roundEnd.scoreboard'),
      padding: const EdgeInsets.all(AppSpace.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Text(
              'SCORES AFTER ROUND ${gameState.roundsPlayed}',
              style: AppText.title18,
            ),
          ),
          for (int index = 0; index < entries.length; index++)
            _ScoreRow(
              key: Key('roundEnd.score.$index'),
              name: entries[index].key,
              seat: names.indexOf(entries[index].key),
              points: entries[index].value,
              leads: entries[index].value == leaderScore && leaderScore > 0,
              field: f,
            ),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    super.key,
    required this.name,
    required this.seat,
    required this.points,
    required this.leads,
    required this.field,
  });

  final String name;

  /// Seat in this round, or -1 for someone who left the table.
  final int seat;
  final int points;
  final bool leads;
  final AppField field;

  @override
  Widget build(BuildContext context) {
    final Color text = leads ? field.onAction : field.on;
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
      decoration: BoxDecoration(
        color: leads ? field.action : null,
        borderRadius: AppRadii.control,
      ),
      child: Row(
        children: <Widget>[
          if (seat >= 0)
            Token(seat: seat, size: 36)
          else
            const EmptySeat(size: 36),
          const SizedBox(width: AppSpace.x3),
          Expanded(
            child: Text(name, style: AppText.strong17.copyWith(color: text)),
          ),
          if (leads) ...<Widget>[
            Icon(Icons.star, size: 20, color: text, semanticLabel: 'Leading'),
            const SizedBox(width: 6),
          ],
          Text(
            '$points ${points == 1 ? 'PT' : 'PTS'}',
            style: AppText.title18.copyWith(color: text),
          ),
        ],
      ),
    );
  }
}

/// The caught imposter's one guess at the word. The table watches.
class _LastChance extends StatelessWidget {
  const _LastChance({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FieldScaffold(
      field: AppField.alarm,
      backdrop: const RingBackdrop(center: Alignment(0, -0.6), slip: kSlip),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ResponsiveFrame(
              shrinkWrap: true,
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.screen),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GuessForm extends StatelessWidget {
  const _GuessForm({
    required this.controller,
    required this.gameState,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final GameState gameState;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final int seat = gameState.players.indexWhere((p) => p.isImposter);
    final String name = seat < 0
        ? 'Imposter'
        : truncateDisplayName(gameState.players[seat].name);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (seat >= 0) Center(child: FlipToken(seat: seat, size: 112)),
        const SizedBox(height: AppSpace.x4),
        const _Headline('LAST CHANCE', key: Key('imposterGuess.title')),
        const SizedBox(height: AppSpace.x3),
        Text(
          '$name, they caught you. Name the secret word and you steal the win. You get one guess.',
          textAlign: TextAlign.center,
          style: AppText.strong17,
        ),
        const SizedBox(height: AppSpace.x5),
        TextField(
          key: const Key('imposterGuess.input'),
          controller: controller,
          autofocus: true,
          textAlign: TextAlign.center,
          style: AppText.strong17.copyWith(fontSize: 22),
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: 'The word is…'),
          onSubmitted: (_) => onSubmit(),
        ),
        const SizedBox(height: AppSpace.x3),
        PrimaryButton(
          buttonKey: const Key('imposterGuess.submit'),
          label: 'Lock it in',
          onPressed: onSubmit,
        ),
      ],
    );
  }
}

class _GuessResult extends StatelessWidget {
  const _GuessResult({
    required this.correct,
    required this.word,
    required this.onContinue,
  });

  final bool correct;
  final String word;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Rings snap into line for the crew, or stay slipped for the steal.
        Center(child: RingMark(size: 148, imposter: correct)),
        const SizedBox(height: AppSpace.x5),
        _Headline(
          correct ? 'NAILED IT' : 'WRONG',
          key: const Key('imposterGuess.resultTitle'),
        ),
        const SizedBox(height: AppSpace.x3),
        Text(
          correct ? 'The imposter steals the win.' : 'The crew keeps the win.',
          style: AppText.strong17,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpace.x5),
        _Fact(label: 'The word was', value: word, big: true),
        const SizedBox(height: AppSpace.x6),
        PrimaryButton(
          buttonKey: const Key('imposterGuess.continue'),
          label: 'See the result',
          onPressed: onContinue,
        ),
      ],
    );
  }
}

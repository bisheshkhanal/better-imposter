import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';
import 'package:better_imposter/core/widgets/mono_counter.dart';
import 'package:better_imposter/core/widgets/paper_card.dart';
import 'package:better_imposter/core/widgets/primary_button.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';
import 'package:better_imposter/core/widgets/stamp.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// End-of-round verdict and session scoreboard.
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
    final isCorrect =
        guess.toLowerCase() == gameState.secretWord.word.trim().toLowerCase();
    ref.read(gameProvider.notifier).imposterGuess(guess);
    setState(() {
      _isCorrect = isCorrect;
      _showResult = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameProvider);
    final needsGuess = gameState.winner == Winner.crew &&
        gameState.config.imposterCount == 1 &&
        gameState.imposterGuess == null;

    return ConfirmQuitScope(
      child: Scaffold(
        body: Stack(
          children: <Widget>[
            _MainContent(gameState: gameState),
            if (needsGuess || _showResult)
              _LastChanceOverlay(
                child: _showResult
                    ? _GuessResult(
                        correct: _isCorrect,
                        onContinue: () => setState(() => _showResult = false),
                      )
                    : _GuessForm(
                        controller: _guessController,
                        gameState: gameState,
                        onSubmit: () => _submitGuess(gameState),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MainContent extends ConsumerWidget {
  const _MainContent({required this.gameState});

  final GameState gameState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCrewWin = gameState.winner == Winner.crew;
    final imposters = gameState.players.where((player) => player.isImposter);
    final accused = <String, int>{};
    for (final id in gameState.votes.values) {
      accused[id] = (accused[id] ?? 0) + 1;
    }
    final topAccused = accused.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final accusedText = topAccused.isEmpty
        ? 'No vote recorded'
        : gameState.players
            .firstWhere((player) => player.id == topAccused.first.key)
            .name;

    return SafeArea(
      bottom: false,
      child: ResponsiveFrame(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.x3,
            AppSpace.screen,
            AppSpace.x8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Expanded(child: MonoCounter('Verdict')),
                  MonoCounter('Round ${gameState.roundsPlayed}'),
                ],
              ),
              const SizedBox(height: AppSpace.x8),
              PaperCard(
                rotation: -1.25,
                tab: 'Case closed',
                padding: const EdgeInsets.all(AppSpace.x6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Stamp(
                          isCrewWin ? 'Crew wins!' : 'Imposter wins!',
                          key: const Key('roundEnd.title'),
                          color: isCrewWin
                              ? AppColors.mintOnPaper
                              : AppColors.signal,
                          fontSize: 40,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.x6),
                    if (gameState.winReason != null)
                      Text(
                        gameState.winReason!,
                        textAlign: TextAlign.center,
                        style: AppText.body16.copyWith(
                          color: AppColors.paperInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    const SizedBox(height: AppSpace.x6),
                    const Divider(color: AppColors.paperInk, thickness: 2),
                    const SizedBox(height: AppSpace.x5),
                    _CaseLine(
                      label: 'The word',
                      value: gameState.secretWord.word.toUpperCase(),
                      display: true,
                    ),
                    const SizedBox(height: AppSpace.x4),
                    _CaseLine(
                      label: imposters.length == 1
                          ? 'The imposter'
                          : 'The imposters',
                      value: imposters.map((player) => player.name).join(', '),
                    ),
                    const SizedBox(height: AppSpace.x4),
                    _CaseLine(label: 'Accused', value: accusedText),
                    if (gameState.imposterGuess != null) ...<Widget>[
                      const SizedBox(height: AppSpace.x4),
                      _CaseLine(
                        label: 'Imposter’s guess',
                        value:
                            '${gameState.imposterGuess} (${gameState.imposterGuess!.trim().toLowerCase() == gameState.secretWord.word.trim().toLowerCase() ? 'Correct' : 'Incorrect'})',
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.x8),
              _Scoreboard(gameState: gameState),
              const SizedBox(height: AppSpace.x8),
              PrimaryButton(
                key: const Key('roundEnd.primaryAction'),
                buttonKey: const Key('roundEnd.playAgainSameSetup'),
                label: 'Same setup',
                onPressed: () => _restartSameSetup(context, ref),
              ),
              const SizedBox(height: AppSpace.x2),
              OutlinedButton(
                key: const Key('roundEnd.playAgainNewCategories'),
                onPressed: () => _changePlayers(context, ref),
                child: const Text('CHANGE PLAYERS'),
              ),
              const SizedBox(height: AppSpace.x1),
              TextButton(
                key: const Key('roundEnd.newGame'),
                style: TextButton.styleFrom(foregroundColor: AppColors.fog),
                onPressed: () => _newGame(context, ref),
                child: const Text('NEW GAME'),
              ),
            ],
          ),
        ),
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

class _CaseLine extends StatelessWidget {
  const _CaseLine(
      {required this.label, required this.value, this.display = false});

  final String label;
  final String value;
  final bool display;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label.toUpperCase(),
          style: AppText.label11.copyWith(
            color: AppColors.paperInk.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: AppSpace.x1),
        Text(
          value,
          style: display
              ? AppText.display40.copyWith(color: AppColors.paperInk)
              : AppText.body16.copyWith(
                  color: AppColors.paperInk,
                  fontWeight: FontWeight.w600,
                ),
        ),
      ],
    );
  }
}

class _Scoreboard extends StatelessWidget {
  const _Scoreboard({required this.gameState});

  final GameState gameState;

  @override
  Widget build(BuildContext context) {
    final entries = gameState.sessionScores.entries.toList()
      ..sort((a, b) {
        final scores = b.value.compareTo(a.value);
        return scores != 0
            ? scores
            : a.key.toLowerCase().compareTo(b.key.toLowerCase());
      });
    final leaderScore = entries.isEmpty ? 0 : entries.first.value;

    return PaperCard(
      key: const Key('roundEnd.scoreboard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'ROUND ${gameState.roundsPlayed} LEDGER',
            style: AppText.label13.copyWith(color: AppColors.paperInk),
          ),
          const SizedBox(height: AppSpace.x3),
          for (int index = 0; index < entries.length; index++) ...<Widget>[
            if (index > 0) const Divider(height: 1, color: AppColors.paperLine),
            Container(
              key: Key('roundEnd.score.$index'),
              padding: const EdgeInsets.symmetric(vertical: AppSpace.x3),
              decoration: entries[index].value == leaderScore
                  ? BoxDecoration(
                      color: AppColors.mintOnPaper.withValues(alpha: 0.08),
                    )
                  : null,
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${index + 1}'.padLeft(2, '0'),
                      style:
                          AppText.label11.copyWith(color: AppColors.paperInk),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      entries[index].key,
                      style: AppText.body16.copyWith(
                        color: AppColors.paperInk,
                        fontWeight: entries[index].value == leaderScore
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  MonoCounter(
                    '${entries[index].value} ${entries[index].value == 1 ? 'PT' : 'PTS'}',
                    color: AppColors.paperInk,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LastChanceOverlay extends StatelessWidget {
  const _LastChanceOverlay({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.ink.withValues(alpha: 0.9),
      child: SafeArea(
        child: Center(
          child: ResponsiveFrame(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.screen),
              child: Container(
                padding: const EdgeInsets.all(AppSpace.x6),
                decoration: BoxDecoration(
                  color: AppColors.ink2,
                  borderRadius: AppRadii.cardBorder,
                  border: Border.all(color: AppColors.line),
                ),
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const MonoCounter('Single attempt', color: AppColors.signal),
        const SizedBox(height: AppSpace.x2),
        Text(
          'LAST CHANCE',
          key: const Key('imposterGuess.title'),
          style: AppText.display40,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpace.x4),
        Text(
          'The crew caught the imposter. Guess the word to steal the win.',
          style: AppText.body16.copyWith(color: AppColors.fog),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpace.x5),
        TextField(
          key: const Key('imposterGuess.input'),
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(labelText: 'Secret word'),
          onSubmitted: (_) => onSubmit(),
        ),
        const SizedBox(height: AppSpace.x5),
        PrimaryButton(
          buttonKey: const Key('imposterGuess.submit'),
          label: 'Submit guess',
          onPressed: onSubmit,
        ),
      ],
    );
  }
}

class _GuessResult extends StatelessWidget {
  const _GuessResult({required this.correct, required this.onContinue});

  final bool correct;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Stamp(
              correct ? 'Guessed it' : 'Wrong',
              key: const Key('imposterGuess.resultTitle'),
              fontSize: 38,
              color: correct ? AppColors.signal : AppColors.mint,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.x8),
        Text(
          correct ? 'The imposter steals the win.' : 'The crew keeps the win.',
          style: AppText.body16.copyWith(color: AppColors.fog),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpace.x5),
        PrimaryButton(
          buttonKey: const Key('imposterGuess.continue'),
          label: 'Continue to verdict',
          onPressed: onContinue,
        ),
      ],
    );
  }
}

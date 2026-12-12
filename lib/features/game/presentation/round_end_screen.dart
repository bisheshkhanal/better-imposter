import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Round end screen — shows results after a round concludes.
///
/// Wrapped in [ConfirmQuitScope] so the user must confirm before
/// navigating away.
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

    final bool needsGuess = gameState.winner == Winner.crew &&
        gameState.config.imposterCount == 1 &&
        gameState.imposterGuess == null;

    final bool showModal = needsGuess || _showResult;

    return ConfirmQuitScope(
      child: Scaffold(
        body: Stack(
          children: [
            _buildMainContent(context, gameState),
            if (showModal)
              Container(
                color:
                    Theme.of(context).colorScheme.scrim.withValues(alpha: 0.7),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(24.0),
                child: Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: _showResult
                        ? _buildResultView(context)
                        : _buildGuessView(context, gameState),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuessView(BuildContext context, GameState gameState) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Imposter\'s Last Chance!',
          key: const Key('imposterGuess.title'),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.error,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Text(
          'The crew caught you, but you get one chance to guess the secret word to steal the win.',
          style: Theme.of(context).textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        TextField(
          key: const Key('imposterGuess.input'),
          controller: _guessController,
          decoration: const InputDecoration(
            labelText: 'Enter secret word',
            border: OutlineInputBorder(),
          ),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submitGuess(gameState),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          key: const Key('imposterGuess.submit'),
          onPressed: () => _submitGuess(gameState),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 12.0),
            child: Text('Submit Guess'),
          ),
        ),
      ],
    );
  }

  Widget _buildResultView(BuildContext context) {
    final color = _isCorrect
        ? Theme.of(context).colorScheme.tertiary
        : Theme.of(context).colorScheme.error;
    final title = _isCorrect ? 'Correct! Imposter wins!' : 'Wrong! Crew wins!';
    final icon = _isCorrect ? Icons.check_circle : Icons.cancel;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(icon, size: 64, color: color),
        const SizedBox(height: 16),
        Text(
          title,
          key: const Key('imposterGuess.resultTitle'),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          key: const Key('imposterGuess.continue'),
          onPressed: () {
            setState(() {
              _showResult = false;
            });
          },
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 12.0),
            child: Text('Continue to Results'),
          ),
        ),
      ],
    );
  }

  Widget _buildMainContent(BuildContext context, GameState gameState) {
    final bool isCrewWin = gameState.winner == Winner.crew;
    final String titleText = isCrewWin ? 'Crew Wins!' : 'Imposter Wins!';
    final Color titleColor = isCrewWin
        ? Theme.of(context).colorScheme.tertiary
        : Theme.of(context).colorScheme.error;

    final List<String> imposterNames = gameState.players
        .where((p) => p.isImposter)
        .map((p) => p.name)
        .toList();
    final String imposterTitle =
        imposterNames.length == 1 ? 'The Imposter' : 'The Imposters';
    final String imposterContent = imposterNames.join(', ');

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  Text(
                    titleText,
                    key: const Key('roundEnd.title'),
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: titleColor,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  if (gameState.winReason != null)
                    Text(
                      gameState.winReason!,
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 16),
                  _buildResultCard(
                    context,
                    title: 'Secret Word',
                    content: gameState.secretWord.word,
                    icon: Icons.vpn_key,
                  ),
                  const SizedBox(height: 8),
                  _buildResultCard(
                    context,
                    title: imposterTitle,
                    content: imposterContent,
                    icon: Icons.person_off,
                    isError: !isCrewWin,
                  ),
                  if (gameState.imposterGuess != null) ...[
                    const SizedBox(height: 8),
                    Builder(
                      builder: (context) {
                        final bool isGuessCorrect =
                            gameState.imposterGuess!.trim().toLowerCase() ==
                                gameState.secretWord.word.trim().toLowerCase();
                        final String guessResultText =
                            isGuessCorrect ? ' (Correct)' : ' (Incorrect)';

                        return _buildResultCard(
                          context,
                          title: 'Imposter\'s Guess',
                          content:
                              '${gameState.imposterGuess!}$guessResultText',
                          icon: isGuessCorrect
                              ? Icons.check_circle
                              : Icons.cancel,
                          isError: !isGuessCorrect,
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                  _buildScoreboard(context, gameState),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    key: const Key('roundEnd.playAgainSameSetup'),
                    onPressed: () async {
                      try {
                        await ref
                            .read(gameProvider.notifier)
                            .restartSameConfig();
                        if (context.mounted) {
                          context.go(AppRoutes.reveal);
                        }
                      } catch (error) {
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
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12.0),
                      child: Text('Play Again (Same Setup)'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const Key('roundEnd.playAgainNewCategories'),
                    onPressed: () {
                      final playerNames = ref
                          .read(gameProvider)
                          .players
                          .map((p) => p.name)
                          .toList();
                      ref.read(gameProvider.notifier).restartSamePlayers();
                      ref
                          .read(setupProvider.notifier)
                          .resetForSamePlayers(playerNames);
                      context.go(AppRoutes.setup);
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12.0),
                      child: Text('Play Again (New Categories)'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    key: const Key('roundEnd.newGame'),
                    onPressed: () {
                      ref.read(gameProvider.notifier).restartFull();
                      ref.read(setupProvider.notifier).resetForNewGame();
                      context.go(AppRoutes.setup);
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12.0),
                      child: Text('New Game'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreboard(BuildContext context, GameState gameState) {
    final entries = gameState.sessionScores.entries.toList()
      ..sort((MapEntry<String, int> a, MapEntry<String, int> b) {
        final int scoreComparison = b.value.compareTo(a.value);
        return scoreComparison != 0
            ? scoreComparison
            : a.key.toLowerCase().compareTo(b.key.toLowerCase());
      });
    return Card(
      key: const Key('roundEnd.scoreboard'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Scoreboard · Round ${gameState.roundsPlayed}',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            for (int index = 0; index < entries.length; index++)
              Padding(
                key: Key('roundEnd.score.$index'),
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text('${index + 1}.'),
                    const SizedBox(width: 8),
                    Expanded(child: Text(entries[index].key)),
                    Text('${entries[index].value}'),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(
    BuildContext context, {
    required String title,
    required String content,
    required IconData icon,
    bool isError = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = isError ? colorScheme.error : colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  content,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

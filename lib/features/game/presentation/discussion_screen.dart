import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Discussion screen — players take turns giving clues.
///
/// Wrapped in [ConfirmQuitScope] to prevent accidental back navigation
/// during active gameplay.
class DiscussionScreen extends ConsumerStatefulWidget {
  const DiscussionScreen({super.key});

  @override
  ConsumerState<DiscussionScreen> createState() => _DiscussionScreenState();
}

class _DiscussionScreenState extends ConsumerState<DiscussionScreen> {
  bool _isWordRevealed = false;
  bool _hasAdvancedTurn = false;

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameProvider);

    // Always wrap in ConfirmQuitScope for consistent back-gesture protection
    return ConfirmQuitScope(
      child: Scaffold(
        body: gameState.players.isEmpty
            ? _buildNoGameState(context)
            : _buildGameContent(context, gameState),
      ),
    );
  }

  Widget _buildNoGameState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Discussion',
            key: const Key('discussion.title'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          Text(
            'No game in progress',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildGameContent(BuildContext context, GameState gameState) {
    final currentPlayer = gameState.players[gameState.currentTurnIndex];
    final displayName = truncateDisplayName(currentPlayer.name);
    final turnNumber = gameState.currentTurnIndex + 1;
    final String turnLabel = !_hasAdvancedTurn
        ? '$displayName goes first · Turn $turnNumber'
        : 'Turn $turnNumber - $displayName';

    return SafeArea(
      key: const Key('discussion.title'),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // Turn label at top
            Text(
              turnLabel,
              key: const Key('discussion.turnLabel'),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Timer (if enabled)
            if (gameState.config.timerEnabled) _buildTimer(context, gameState),

            const Spacer(),

            // Word reveal area (if revealed)
            if (_isWordRevealed) _buildRevealedWord(context, gameState),

            const Spacer(),

            // Bottom controls
            Column(
              children: [
                // Reveal word button
                TextButton.icon(
                  key: const Key('discussion.revealWord'),
                  onPressed: () => _showRevealConfirmation(context, gameState),
                  icon: const Icon(Icons.visibility, size: 18),
                  label: const Text('Reveal Word'),
                ),
                const SizedBox(height: 16),

                // Next turn button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    key: const Key('discussion.nextTurn'),
                    onPressed: () => _handleNextTurn(),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16.0),
                      child: Text('Next Turn'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Start voting button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    key: const Key('discussion.startVoting'),
                    onPressed: () => _handleStartVoting(),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16.0),
                      child: Text('Start Voting'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimer(BuildContext context, GameState gameState) {
    final isTimeUp = gameState.remainingSeconds <= 0;
    final totalSeconds = gameState.config.timerSeconds;
    final progress = totalSeconds > 0
        ? (gameState.remainingSeconds / totalSeconds).clamp(0.0, 1.0)
        : 0.0;
    final minutes = gameState.remainingSeconds ~/ 60;
    final seconds = gameState.remainingSeconds % 60;
    final timeString =
        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    final accentColor = isTimeUp
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.primary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: Theme.of(context).colorScheme.outlineVariant,
            valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            minHeight: 4,
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          key: const Key('discussion.timer'),
          onTap: () {
            if (gameState.isTimerPaused) {
              ref.read(gameProvider.notifier).resumeTimer();
            } else {
              ref.read(gameProvider.notifier).pauseTimer();
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: isTimeUp
                  ? Theme.of(context).colorScheme.errorContainer
                  : Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isTimeUp)
                  Text(
                    "Time's Up!",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.bold,
                        ),
                  )
                else ...[
                  Icon(
                    gameState.isTimerPaused ? Icons.pause : Icons.play_arrow,
                    color: accentColor,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    timeString,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRevealedWord(BuildContext context, GameState gameState) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Secret Word:',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.secondary,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            gameState.secretWord.word,
            style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.secondary,
                ),
          ),
        ],
      ),
    );
  }

  void _showRevealConfirmation(BuildContext context, GameState gameState) {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Reveal Secret Word?'),
          content: Text(
            'This will show the secret word "${gameState.secretWord.word}" to everyone. '
            'Are you sure you want to reveal it?',
          ),
          actions: <Widget>[
            TextButton(
              key: const Key('discussion.revealCancel'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              key: const Key('discussion.revealConfirm'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                setState(() {
                  _isWordRevealed = true;
                });
              },
              child: const Text('Reveal'),
            ),
          ],
        );
      },
    );
  }

  void _handleNextTurn() {
    ref.read(gameProvider.notifier).advanceTurn();
    setState(() => _hasAdvancedTurn = true);
  }

  void _handleStartVoting() {
    ref.read(gameProvider.notifier).startVoting();
    context.go(AppRoutes.voting);
  }
}

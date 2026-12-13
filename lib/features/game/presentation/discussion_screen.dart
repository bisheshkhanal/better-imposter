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
import 'package:better_imposter/core/widgets/section_label.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Discussion screen with timer, rotating speaker and private vote handoff.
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
    return ConfirmQuitScope(
      child: Scaffold(
        body: gameState.players.isEmpty
            ? _buildNoGameState()
            : _buildGameContent(context, gameState),
      ),
    );
  }

  Widget _buildNoGameState() {
    return SafeArea(
      child: ResponsiveFrame(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'DISCUSSION',
                key: const Key('discussion.title'),
                style: AppText.display40,
              ),
              const SizedBox(height: AppSpace.x3),
              Text(
                'No game in progress',
                style: AppText.body14.copyWith(color: AppColors.fog),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGameContent(BuildContext context, GameState gameState) {
    final currentPlayer = gameState.players[gameState.currentTurnIndex];
    final displayName = truncateDisplayName(currentPlayer.name);
    final isFirstTurn = !_hasAdvancedTurn &&
        gameState.currentTurnIndex == gameState.firstTurnIndex;

    return SafeArea(
      key: const Key('discussion.title'),
      bottom: false,
      child: ResponsiveFrame(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            return Column(
              children: <Widget>[
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.screen,
                      AppSpace.x3,
                      AppSpace.screen,
                      AppSpace.x6,
                    ),
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: constraints.maxHeight - 92),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              const Expanded(child: MonoCounter('Discussion')),
                              IconButton(
                                key: const Key('discussion.pauseTimer'),
                                tooltip: gameState.isTimerPaused
                                    ? 'Resume timer'
                                    : 'Pause timer',
                                onPressed: gameState.config.timerEnabled &&
                                        gameState.remainingSeconds > 0
                                    ? _toggleTimer
                                    : null,
                                icon: Icon(
                                  gameState.isTimerPaused
                                      ? Icons.play_arrow
                                      : Icons.pause,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpace.x5),
                          if (gameState.config.timerEnabled)
                            _buildTimer(gameState),
                          const SizedBox(height: AppSpace.x6),
                          Row(
                            children: <Widget>[
                              MonoCounter(
                                'Speaking',
                                color: AppColors.fog,
                              ),
                              if (isFirstTurn) ...<Widget>[
                                const SizedBox(width: AppSpace.x2),
                                const _FirstUpMarker(),
                              ],
                            ],
                          ),
                          const SizedBox(height: AppSpace.x2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              displayName.toUpperCase(),
                              key: const Key('discussion.turnLabel'),
                              maxLines: 1,
                              style: AppText.display72,
                            ),
                          ),
                          const SizedBox(height: AppSpace.x2),
                          MonoCounter(
                            'Turn ${gameState.currentTurnIndex + 1} / ${gameState.players.length}',
                            color: AppColors.fog,
                          ),
                          const SizedBox(height: AppSpace.x5),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              key: const Key('discussion.revealWord'),
                              onPressed: () =>
                                  _showRevealConfirmation(context, gameState),
                              icon: const Icon(Icons.visibility_outlined,
                                  size: 18),
                              label: const Text('REVEAL WORD'),
                            ),
                          ),
                          const SizedBox(height: AppSpace.x5),
                          const SectionLabel('Turn order'),
                          const SizedBox(height: AppSpace.x3),
                          _TurnOrder(gameState: gameState),
                          const SizedBox(height: AppSpace.x5),
                          if (_isWordRevealed) ...<Widget>[
                            PaperCard(
                              padding: const EdgeInsets.all(AppSpace.x5),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  MonoCounter(
                                    'The word',
                                    color: AppColors.paperInk
                                        .withValues(alpha: 0.6),
                                  ),
                                  const SizedBox(height: AppSpace.x2),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      gameState.secretWord.word.toUpperCase(),
                                      style: AppText.display40.copyWith(
                                        color: AppColors.paperInk,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpace.x4),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                _BottomActions(
                    onNext: _handleNextTurn, onVote: _handleStartVoting),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTimer(GameState gameState) {
    final seconds = gameState.remainingSeconds;
    final isTimeUp = seconds <= 0;
    final color = isTimeUp
        ? AppColors.signal
        : seconds < 30
            ? AppColors.amber
            : AppColors.bone;
    final timeString =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

    return GestureDetector(
      key: const Key('discussion.timer'),
      behavior: HitTestBehavior.opaque,
      onTap: seconds > 0 ? _toggleTimer : null,
      child: Column(
        children: <Widget>[
          Text(
            isTimeUp ? "TIME'S UP" : timeString,
            style: AppText.monoDigits.copyWith(
              color: color,
              fontSize: isTimeUp ? 48 : 64,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpace.x2),
          MonoCounter(
            isTimeUp
                ? 'Discussion continues'
                : gameState.isTimerPaused
                    ? 'Timer paused'
                    : seconds < 30
                        ? 'Final seconds'
                        : 'Time remaining',
            color: isTimeUp ? AppColors.signal : AppColors.fog,
          ),
          const SizedBox(height: AppSpace.x4),
          LinearProgressIndicator(
            value: gameState.config.timerSeconds > 0
                ? (seconds / gameState.config.timerSeconds).clamp(0.0, 1.0)
                : 0,
            minHeight: 4,
            color: color,
            backgroundColor: AppColors.line,
          ),
        ],
      ),
    );
  }

  void _toggleTimer() {
    if (ref.read(gameProvider).isTimerPaused) {
      ref.read(gameProvider.notifier).resumeTimer();
    } else {
      ref.read(gameProvider.notifier).pauseTimer();
    }
  }

  Future<void> _showRevealConfirmation(
    BuildContext context,
    GameState gameState,
  ) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('REVEAL THE WORD?'),
        content: const Text(
          'Everyone will see the secret. This cannot be undone.',
        ),
        actions: <Widget>[
          TextButton(
            key: const Key('discussion.revealCancel'),
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('CANCEL'),
          ),
          PrimaryButton(
            buttonKey: const Key('discussion.revealConfirm'),
            label: 'Reveal',
            onPressed: () {
              Navigator.of(dialogContext).pop();
              setState(() => _isWordRevealed = true);
            },
          ),
        ],
      ),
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

class _FirstUpMarker extends StatelessWidget {
  const _FirstUpMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.signalDim,
        border: Border.all(color: AppColors.signal),
        borderRadius: AppRadii.chipBorder,
      ),
      child: Text(
        'FIRST UP',
        style: AppText.label11.copyWith(color: AppColors.onSignal),
      ),
    );
  }
}

class _TurnOrder extends StatelessWidget {
  const _TurnOrder({required this.gameState});

  final GameState gameState;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const Key('discussion.turnOrder'),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < gameState.players.length; i++)
            Padding(
              padding: EdgeInsets.only(
                  right: i == gameState.players.length - 1 ? 0 : AppSpace.x2),
              child: Container(
                constraints: const BoxConstraints(minWidth: 72),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: i == gameState.currentTurnIndex
                      ? AppColors.signalDim
                      : AppColors.ink2,
                  border: Border.all(
                    color: i == gameState.currentTurnIndex
                        ? AppColors.signal
                        : AppColors.line,
                  ),
                  borderRadius: AppRadii.chipBorder,
                ),
                child: Text(
                  truncateDisplayName(gameState.players[i].name).toUpperCase(),
                  style: AppText.label11.copyWith(
                    color: i == gameState.currentTurnIndex
                        ? AppColors.onSignal
                        : AppColors.fog,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({required this.onNext, required this.onVote});

  final VoidCallback onNext;
  final VoidCallback onVote;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.ink,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.x3,
            AppSpace.screen,
            AppSpace.x3,
          ),
          child: Column(
            children: <Widget>[
              SecondaryButton(
                buttonKey: const Key('discussion.nextTurn'),
                label: 'Next speaker',
                icon: Icons.arrow_forward,
                onPressed: onNext,
              ),
              const SizedBox(height: AppSpace.x2),
              PrimaryButton(
                buttonKey: const Key('discussion.startVoting'),
                label: 'Start the vote',
                onPressed: onVote,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

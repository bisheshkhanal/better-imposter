import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Internal state for the reveal card interaction.
enum _RevealState {
  /// Initial state: card shows "Tap to Reveal"
  hidden,

  /// Word/role is visible on screen
  revealed,

  /// Word was revealed then hidden again; player is ready to pass
  hiddenEligibleForNext,
}

/// Word reveal screen — each player taps to see their role & word.
///
/// Wrapped in [ConfirmQuitScope] to prevent accidental back navigation
/// (no peeking at previous players' words).
class RevealScreen extends ConsumerStatefulWidget {
  const RevealScreen({super.key});

  @override
  ConsumerState<RevealScreen> createState() => _RevealScreenState();
}

class _RevealScreenState extends ConsumerState<RevealScreen>
    with WidgetsBindingObserver {
  _RevealState _revealState = _RevealState.hidden;

  bool get _canAdvanceToNext =>
      _revealState == _RevealState.hiddenEligibleForNext;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enableWakeLock();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disableWakeLock();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    // On screen rotation / resize, force the card back to hidden state
    // to prevent sensitive information from being exposed unintentionally
    // to bystanders during orientation changes.
    if (_revealState == _RevealState.revealed) {
      setState(() {
        _revealState = _RevealState.hidden;
      });
    }
  }

  Future<void> _enableWakeLock() async {
    // Graceful failure: wakelock is optional, don't crash if unavailable
    try {
      await WakelockPlus.enable();
    } catch (_) {
      // Wakelock not available on this platform or failed to enable.
      // Continue without wakelock — not a critical error.
    }
  }

  Future<void> _disableWakeLock() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {
      // Ignore failures on disable.
    }
  }

  void _handleTapCard() {
    setState(() {
      switch (_revealState) {
        case _RevealState.hidden:
          _revealState = _RevealState.revealed;
        case _RevealState.revealed:
          _revealState = _RevealState.hiddenEligibleForNext;
        case _RevealState.hiddenEligibleForNext:
          break; // Locked — no re-reveal allowed
      }
    });
  }

  void _handleNextPlayer() {
    final gameState = ref.read(gameProvider);
    final isLastPlayer =
        gameState.currentPlayerIndex >= gameState.players.length - 1;

    if (isLastPlayer) {
      // Transition to discussion screen
      ref.read(gameProvider.notifier).advanceReveal();
      context.go(AppRoutes.discussion);
    } else {
      // Advance to next player and reset reveal state
      ref.read(gameProvider.notifier).advanceReveal();
      setState(() {
        _revealState = _RevealState.hidden;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameProvider);
    final currentPlayer = gameState.players.isEmpty
        ? null
        : gameState.players[gameState.currentPlayerIndex];

    // Always wrap in ConfirmQuitScope for consistent back-gesture protection
    return ConfirmQuitScope(
      child: Scaffold(
        body: currentPlayer == null
            ? _buildNoGameState(context)
            : _buildGameContent(context, gameState, currentPlayer),
      ),
    );
  }

  Widget _buildNoGameState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Reveal',
            key: const Key('reveal.title'),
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

  Widget _buildGameContent(
    BuildContext context,
    GameState gameState,
    Player currentPlayer,
  ) {
    final displayName = truncateDisplayName(currentPlayer.name);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const Spacer(flex: 1),
            // Handoff text
            Text(
              'Hand the phone to',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              displayName,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const Spacer(flex: 1),
            // Tap card
            _buildTapCard(context, gameState, currentPlayer),
            const Spacer(flex: 2),
            // Next player button
            if (_canAdvanceToNext)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const Key('reveal.nextPlayer'),
                  onPressed: _handleNextPlayer,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.0),
                    child: Text('Pass to Next Player'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTapCard(
    BuildContext context,
    GameState gameState,
    Player currentPlayer,
  ) {
    final isRevealed = _revealState == _RevealState.revealed;
    final isImposter = currentPlayer.isImposter;

    Color borderColor = Theme.of(context).colorScheme.primary;
    Color bgColor = Theme.of(context).colorScheme.primaryContainer;

    if (isRevealed) {
      if (isImposter) {
        borderColor = Theme.of(context).colorScheme.error;
        bgColor = Theme.of(context).colorScheme.errorContainer;
      } else {
        borderColor = Theme.of(context).colorScheme.primary;
        bgColor = Theme.of(context).colorScheme.primaryContainer;
      }
    }

    return GestureDetector(
      key: const Key('reveal.tapCard'),
      onTap: _handleTapCard,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (Widget child, Animation<double> animation) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOut),
              ),
              child: child,
            ),
          );
        },
        child: Container(
          key: ValueKey(isRevealed),
          width: double.infinity,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: borderColor,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
              if (isRevealed)
                BoxShadow(
                  color: borderColor.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
            ],
          ),
          child: isRevealed
              ? _buildRevealedContent(context, gameState, currentPlayer)
              : _buildHiddenContent(context, isLocked: _revealState == _RevealState.hiddenEligibleForNext),
        ),
      ),
    );
  }

  Widget _buildHiddenContent(BuildContext context, {bool isLocked = false}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isLocked) ...[
          Icon(
            Icons.lock_outline,
            key: const Key('reveal.lockIcon'),
            size: 64,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'Hidden',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
        ] else ...[
          Icon(
            Icons.touch_app,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'Tap to Reveal',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  Widget _buildRevealedContent(
    BuildContext context,
    GameState gameState,
    Player currentPlayer,
  ) {
    if (currentPlayer.isImposter) {
      return _buildImposterContent(context, gameState);
    } else {
      return _buildCrewmateContent(context, currentPlayer);
    }
  }

  Widget _buildCrewmateContent(BuildContext context, Player currentPlayer) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'The word is:',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Text(
          currentPlayer.assignedWord?.word ?? '',
          key: const Key('reveal.wordText'),
          style: Theme.of(context).textTheme.displayMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Text(
          'Tap again to hide',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildImposterContent(BuildContext context, GameState gameState) {
    final showHints =
        gameState.config.hintEnabled && gameState.secretWord.hints.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'YOU ARE THE IMPOSTER',
          key: const Key('reveal.imposterText'),
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.error,
              ),
          textAlign: TextAlign.center,
        ),
        if (showHints) ...[
          const SizedBox(height: 24),
          Text(
            'Hints:',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            key: const Key('reveal.hints'),
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: gameState.secretWord.hints
                .map(
                  (hint) => Chip(
                    label: Text(hint),
                    backgroundColor:
                        Theme.of(context).colorScheme.secondaryContainer,
                  ),
                )
                .toList(),
          ),
        ],
        const SizedBox(height: 24),
        Text(
          'Tap again to hide',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Sequential private voting screen.
///
/// Wrapped in [ConfirmQuitScope] to prevent accidental back navigation.
class VotingScreen extends ConsumerStatefulWidget {
  const VotingScreen({super.key});

  @override
  ConsumerState<VotingScreen> createState() => _VotingScreenState();
}

class _VotingScreenState extends ConsumerState<VotingScreen> {
  String? _selectedPlayerId;
  bool _showFinalConfirmation = false;
  Timer? _roundEndNavigationTimer;

  @override
  void dispose() {
    _roundEndNavigationTimer?.cancel();
    super.dispose();
  }

  void _handleSubmitVote() {
    if (_selectedPlayerId == null) return;

    ref.read(gameProvider.notifier).submitVote(_selectedPlayerId!);

    final newState = ref.read(gameProvider);

    if (newState.phase == GamePhase.ended) {
      // All votes submitted and round ended
      setState(() {
        _showFinalConfirmation = true;
      });
      _roundEndNavigationTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) {
          context.go(AppRoutes.roundEnd);
        }
      });
    } else if (newState.phase == GamePhase.voting) {
      // Either next voter or re-vote
      setState(() {
        _selectedPlayerId = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showFinalConfirmation) {
      return ConfirmQuitScope(
        child: Scaffold(
          body: Center(
            child: Text(
              'All votes submitted!',
              key: const Key('voting.allVotesSubmitted'),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
        ),
      );
    }

    final gameState = ref.watch(gameProvider);

    if (gameState.players.isEmpty || gameState.phase != GamePhase.voting) {
      return const ConfirmQuitScope(
        child: Scaffold(
          body: Center(child: Text('No voting in progress')),
        ),
      );
    }

    final currentVoter = gameState.players[gameState.currentVoterIndex];
    final voteablePlayers =
        gameState.players.where((p) => p.id != currentVoter.id).toList();

    final displayName = truncateDisplayName(currentVoter.name);

    return ConfirmQuitScope(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(flex: 1),
                Text(
                  'Hand the phone to',
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  displayName,
                  key: const Key('voting.currentVoterName'),
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
                const Spacer(flex: 1),
                Text(
                  'Who is the imposter?',
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Expanded(
                  flex: 6,
                  child: ListView.builder(
                    itemCount: voteablePlayers.length,
                    itemBuilder: (context, index) {
                      final player = voteablePlayers[index];
                      final isSelected = _selectedPlayerId == player.id;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: InkWell(
                          key: Key('voting.playerCard.${player.id}'),
                          onTap: () {
                            setState(() {
                              _selectedPlayerId = player.id;
                            });
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            curve: Curves.easeOut,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Theme.of(context)
                                      .colorScheme
                                      .primaryContainer
                                  : Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.outline,
                                width: isSelected ? 1.5 : 1,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary
                                            .withValues(alpha: 0.12),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Row(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  width: 3,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Icon(
                                  isSelected
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                  color: isSelected
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    player.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: isSelected
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .onPrimaryContainer
                                              : Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  key: const Key('voting.submitVote'),
                  onPressed:
                      _selectedPlayerId == null ? null : _handleSubmitVote,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.0),
                    child: Text('Submit Vote'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

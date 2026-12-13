import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';
import 'package:better_imposter/core/widgets/mono_counter.dart';
import 'package:better_imposter/core/widgets/primary_button.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';
import 'package:better_imposter/core/widgets/section_label.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Sequential private voting screen.
class VotingScreen extends ConsumerStatefulWidget {
  const VotingScreen({super.key});

  @override
  ConsumerState<VotingScreen> createState() => _VotingScreenState();
}

class _VotingScreenState extends ConsumerState<VotingScreen> {
  String? _selectedPlayerId;
  bool _showFinalConfirmation = false;
  Timer? _roundEndNavigationTimer;
  Map<String, int> _finalTally = const <String, int>{};

  @override
  void dispose() {
    _roundEndNavigationTimer?.cancel();
    super.dispose();
  }

  void _handleSubmitVote() {
    final selected = _selectedPlayerId;
    if (selected == null) return;

    ref.read(gameProvider.notifier).submitVote(selected);
    final newState = ref.read(gameProvider);

    if (newState.phase == GamePhase.ended) {
      final tally = <String, int>{};
      for (final id in newState.votes.values) {
        tally[id] = (tally[id] ?? 0) + 1;
      }
      setState(() {
        _finalTally = tally;
        _showFinalConfirmation = true;
      });
      _roundEndNavigationTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) context.go(AppRoutes.roundEnd);
      });
    } else if (newState.phase == GamePhase.voting) {
      setState(() => _selectedPlayerId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showFinalConfirmation) {
      final gameState = ref.watch(gameProvider);
      return ConfirmQuitScope(
        child: Scaffold(
          body: SafeArea(
            child: ResponsiveFrame(
              child: _TallyMoment(gameState: gameState, tally: _finalTally),
            ),
          ),
        ),
      );
    }

    final gameState = ref.watch(gameProvider);
    if (gameState.players.isEmpty || gameState.phase != GamePhase.voting) {
      return const ConfirmQuitScope(
        child: Scaffold(body: Center(child: Text('No voting in progress'))),
      );
    }

    final currentVoter = gameState.players[gameState.currentVoterIndex];
    final selectedPlayer = gameState.players
        .where((player) => player.id == _selectedPlayerId)
        .firstOrNull;

    return ConfirmQuitScope(
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: ResponsiveFrame(
            child: Column(
              children: <Widget>[
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.screen,
                      AppSpace.x3,
                      AppSpace.screen,
                      AppSpace.x5,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const Expanded(child: MonoCounter('Voting')),
                            MonoCounter(
                              'Voter ${gameState.currentVoterIndex + 1}/${gameState.players.length}',
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.x6),
                        const Center(child: MonoCounter('Pass to')),
                        const SizedBox(height: AppSpace.x1),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            truncateDisplayName(currentVoter.name)
                                .toUpperCase(),
                            key: const Key('voting.currentVoterName'),
                            style: AppText.display72,
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(height: AppSpace.x2),
                        Text(
                          'Who is the imposter?',
                          textAlign: TextAlign.center,
                          style: AppText.body16.copyWith(color: AppColors.fog),
                        ),
                        if (gameState.voteRound > 1) ...<Widget>[
                          const SizedBox(height: AppSpace.x5),
                          _TieNotice(round: gameState.voteRound),
                        ],
                        const SizedBox(height: AppSpace.x6),
                        const SectionLabel('Suspects'),
                        const SizedBox(height: AppSpace.x3),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: gameState.players.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: AppSpace.x2,
                            crossAxisSpacing: AppSpace.x2,
                            childAspectRatio: 1.55,
                          ),
                          itemBuilder: (BuildContext context, int index) {
                            final player = gameState.players[index];
                            return _SuspectCard(
                              player: player,
                              index: index,
                              disabled: player.id == currentVoter.id,
                              selected: _selectedPlayerId == player.id,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedPlayerId = player.id);
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: const BoxDecoration(
                    color: AppColors.ink,
                    border: Border(top: BorderSide(color: AppColors.line)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.screen),
                      child: PrimaryButton(
                        buttonKey: const Key('voting.submitVote'),
                        label: selectedPlayer == null
                            ? 'Choose a suspect'
                            : 'Accuse ${truncateDisplayName(selectedPlayer.name)}',
                        onPressed:
                            selectedPlayer == null ? null : _handleSubmitVote,
                      ),
                    ),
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

class _SuspectCard extends StatelessWidget {
  const _SuspectCard({
    required this.player,
    required this.index,
    required this.disabled,
    required this.selected,
    required this.onTap,
  });

  final dynamic player;
  final int index;
  final bool disabled;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      enabled: !disabled,
      label: disabled ? '${player.name}, your card' : 'Accuse ${player.name}',
      child: InkWell(
        key: Key('voting.playerCard.${player.id}'),
        onTap: disabled ? null : onTap,
        borderRadius: AppRadii.cardBorder,
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppDurations.select),
          padding: const EdgeInsets.all(AppSpace.x3),
          decoration: BoxDecoration(
            color: selected ? AppColors.signalDim : AppColors.ink2,
            borderRadius: AppRadii.cardBorder,
            border: Border.all(
              color: selected ? AppColors.signal : AppColors.line,
              width: selected ? 2 : 1,
            ),
          ),
          child: Opacity(
            opacity: disabled ? 0.42 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                MonoCounter(
                  'S-${(index + 1).toString().padLeft(2, '0')}',
                  color: selected ? AppColors.signal : AppColors.fog,
                ),
                const Spacer(),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        truncateDisplayName(player.name).toUpperCase(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.title22,
                      ),
                    ),
                    if (disabled)
                      const Icon(Icons.lock_outline,
                          size: 17, color: AppColors.fog),
                  ],
                ),
                if (disabled) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    'YOU',
                    style: AppText.label11.copyWith(color: AppColors.fog),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TieNotice extends StatelessWidget {
  const _TieNotice({required this.round});

  final int round;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('voting.revoteLabel'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.ink2,
        border: Border.all(color: AppColors.amber),
        borderRadius: AppRadii.cardBorder,
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.balance, color: AppColors.amber),
          const SizedBox(width: AppSpace.x3),
          Expanded(
            child: Text(
              'TIE. RE-VOTE $round OF 3',
              style: AppText.label12.copyWith(color: AppColors.amber),
            ),
          ),
        ],
      ),
    );
  }
}

class _TallyMoment extends StatelessWidget {
  const _TallyMoment({required this.gameState, required this.tally});

  final GameState gameState;
  final Map<String, int> tally;

  @override
  Widget build(BuildContext context) {
    final entries = gameState.players
        .map((player) => MapEntry(player, tally[player.id] ?? 0))
        .where((entry) => entry.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = tally.values.fold<int>(0, (sum, count) => sum + count);

    return Padding(
      key: const Key('voting.allVotesSubmitted'),
      padding: const EdgeInsets.all(AppSpace.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Spacer(),
          const MonoCounter('Tally complete', color: AppColors.signal),
          const SizedBox(height: AppSpace.x3),
          Text('THE VOTES ARE IN', style: AppText.display40),
          const SizedBox(height: AppSpace.x8),
          for (final entry in entries) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    entry.key.name.toUpperCase(),
                    style: AppText.label12.copyWith(color: AppColors.bone),
                  ),
                ),
                MonoCounter('${entry.value}', color: AppColors.signal),
              ],
            ),
            const SizedBox(height: AppSpace.x2),
            LinearProgressIndicator(
              value: total == 0 ? 0 : entry.value / total,
              minHeight: 8,
              color: AppColors.signal,
              backgroundColor: AppColors.line,
            ),
            const SizedBox(height: AppSpace.x4),
          ],
          const Spacer(),
          const MonoCounter('Filing the verdict...', color: AppColors.fog),
        ],
      ),
    );
  }
}

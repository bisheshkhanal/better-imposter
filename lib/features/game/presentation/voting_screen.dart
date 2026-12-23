import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/art/rings.dart';
import 'package:better_imposter/core/art/token.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/action_bar.dart';
import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';
import 'package:better_imposter/core/widgets/field_scaffold.dart';
import 'package:better_imposter/core/widgets/fit_name.dart';
import 'package:better_imposter/core/widgets/keep_awake.dart';
import 'package:better_imposter/core/widgets/phase_header.dart';
import 'package:better_imposter/core/widgets/primary_button.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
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
      _roundEndNavigationTimer = Timer(AppDurations.tally, () {
        if (mounted) context.go(AppRoutes.roundEnd);
      });
    } else if (newState.phase == GamePhase.voting) {
      setState(() => _selectedPlayerId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameProvider);
    if (_showFinalConfirmation) {
      return ConfirmQuitScope(
        child: KeepAwake(
          child: FieldScaffold(
            field: AppField.talk,
            backdrop: const RingBackdrop(center: Alignment(-0.9, -1)),
            child: SafeArea(
              child: ResponsiveFrame(
                child: _TallyMoment(gameState: gameState, tally: _finalTally),
              ),
            ),
          ),
        ),
      );
    }

    if (gameState.players.isEmpty || gameState.phase != GamePhase.voting) {
      return const ConfirmQuitScope(
        child: FieldScaffold(
          field: AppField.hidden,
          child: Center(child: Text('No voting in progress')),
        ),
      );
    }

    final currentVoter = gameState.players[gameState.currentVoterIndex];
    final selectedPlayer = gameState.players
        .where((player) => player.id == _selectedPlayerId)
        .firstOrNull;

    return ConfirmQuitScope(
      child: KeepAwake(
        child: FieldScaffold(
          field: AppField.hidden,
          child: Column(
            children: <Widget>[
              Expanded(
                child: SafeArea(
                  bottom: false,
                  // A new voter gets a fresh subtree: no fading highlight and
                  // no scroll position left over from the previous vote.
                  child: SingleChildScrollView(
                    key: ValueKey<String>(
                        '${gameState.voteRound}/${gameState.currentVoterIndex}'),
                    child: ResponsiveFrame(
                      shrinkWrap: true,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(AppSpace.screen,
                            AppSpace.x1, AppSpace.screen, AppSpace.x6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            PhaseHeader(
                              'Vote ${gameState.currentVoterIndex + 1} of ${gameState.players.length}',
                              actions: const <Widget>[QuitButton()],
                            ),
                            const SizedBox(height: AppSpace.x2),
                            Text(
                              'For your eyes only',
                              textAlign: TextAlign.center,
                              style: AppText.body17
                                  .copyWith(color: AppField.hidden.muted),
                            ),
                            FitName(
                              truncateDisplayName(currentVoter.name),
                              textKey: const Key('voting.currentVoterName'),
                            ),
                            const SizedBox(height: AppSpace.x1),
                            Text(
                              'Who is the imposter?',
                              textAlign: TextAlign.center,
                              style: AppText.strong17,
                            ),
                            if (gameState.voteRound > 1) ...<Widget>[
                              const SizedBox(height: AppSpace.x4),
                              _TieNotice(round: gameState.voteRound),
                            ],
                            const SizedBox(height: AppSpace.x5),
                            _Ballot(
                              players: gameState.players,
                              voterId: currentVoter.id,
                              selectedId: _selectedPlayerId,
                              onSelect: (String id) {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedPlayerId = id);
                              },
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
                  buttonKey: const Key('voting.submitVote'),
                  label: selectedPlayer == null
                      ? 'Pick a player'
                      : 'Accuse ${truncateDisplayName(selectedPlayer.name)}',
                  onPressed: selectedPlayer == null ? null : _handleSubmitVote,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Everyone at the table as tappable tokens, two or three to a row.
class _Ballot extends StatelessWidget {
  const _Ballot({
    required this.players,
    required this.voterId,
    required this.selectedId,
    required this.onSelect,
  });

  final List<Player> players;
  final String voterId;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final double textScale = MediaQuery.textScalerOf(context).scale(10) / 10;
    // Three to a row only when no name has to break inside a word.
    final int longest = players
        .expand((Player p) => p.name.split(RegExp(r'[\s-]')))
        .fold<int>(0, (int most, String word) => math.max(most, word.length));
    final int columns = players.length > 4 && longest * textScale <= 9 ? 3 : 2;
    return Column(
      children: <Widget>[
        for (int start = 0; start < players.length; start += columns)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.x2),
            // Cards in a row share the height of the tallest name.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (int i = start; i < start + columns; i++) ...<Widget>[
                    if (i > start) const SizedBox(width: AppSpace.x2),
                    Expanded(
                      child: i >= players.length
                          ? const SizedBox.shrink()
                          : _PlayerCard(
                              player: players[i],
                              seat: i,
                              disabled: players[i].id == voterId,
                              selected: players[i].id == selectedId,
                              onTap: () => onSelect(players[i].id),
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
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.player,
    required this.seat,
    required this.disabled,
    required this.selected,
    required this.onTap,
  });

  final Player player;
  final int seat;
  final bool disabled;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppField f = AppField.of(context);
    final Color text = selected
        ? f.onAction
        : disabled
            ? f.muted
            : f.on;
    return Semantics(
      button: true,
      selected: selected,
      enabled: !disabled,
      excludeSemantics: true,
      onTap: disabled ? null : onTap,
      label: disabled ? '${player.name}, that is you' : 'Accuse ${player.name}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('voting.playerCard.${player.id}'),
          onTap: disabled ? null : onTap,
          borderRadius: AppRadii.panel,
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppDurations.select),
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
            decoration: BoxDecoration(
              color: selected
                  ? f.action
                  : disabled
                      ? Colors.transparent
                      : f.panel,
              borderRadius: AppRadii.panel,
              border: Border.all(
                color: disabled ? f.panel : Colors.transparent,
                width: 2,
              ),
            ),
            child: Column(
              children: <Widget>[
                Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Opacity(
                      opacity: disabled ? 0.3 : 1,
                      child: Token(seat: seat, size: 68),
                    ),
                    if (selected)
                      const Positioned(
                        right: -8,
                        top: -6,
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.ink,
                          child: Icon(Icons.check,
                              size: 20, color: AppColors.butter),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.x2),
                Text(
                  truncateDisplayName(player.name),
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: (player.name.length > 14
                          ? AppText.strong15
                          : AppText.strong17)
                      .copyWith(color: text),
                ),
                if (disabled)
                  Text('You', style: AppText.body15.copyWith(color: text)),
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.tomato,
        borderRadius: AppRadii.control,
      ),
      child: Text(
        round == 3
            ? 'Tied again. Vote 3 of 3: one more tie and the imposter wins.'
            : 'It’s a tie. Vote $round of 3.',
        textAlign: TextAlign.center,
        style: AppText.strong17.copyWith(color: AppColors.ink),
      ),
    );
  }
}

/// The count: votes land one round at a time, in seating order so nothing is
/// given away early, then the accused grows and everyone else steps back.
class _TallyMoment extends StatefulWidget {
  const _TallyMoment({required this.gameState, required this.tally});

  final GameState gameState;
  final Map<String, int> tally;

  @override
  State<_TallyMoment> createState() => _TallyMomentState();
}

class _TallyMomentState extends State<_TallyMoment>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: AppDurations.tally);
  bool _started = false;
  int _landed = 0;

  /// When the last vote has landed and the result shows, as fractions.
  static const double _countTo = 0.45;
  static const double _resultAt = 0.55;

  int get _most => widget.tally.values.fold<int>(0, math.max);

  int _votesShown(double t) =>
      (t / _countTo * _most).ceil().clamp(0, _most).toInt();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
      HapticFeedback.heavyImpact();
      return;
    }
    bool shown = false;
    _controller.addListener(() {
      final int votes = _votesShown(_controller.value);
      if (votes > _landed) {
        _landed = votes;
        HapticFeedback.lightImpact();
      }
      if (!shown && _controller.value >= _resultAt) {
        shown = true;
        HapticFeedback.heavyImpact();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<Player> players = widget.gameState.players;
    final List<int> seats = <int>[
      for (int i = 0; i < players.length; i++)
        if ((widget.tally[players[i].id] ?? 0) > 0) i,
    ];
    final int most = _most;
    final int leaders = widget.tally.values.where((int v) => v == most).length;
    final double base = seats.length <= 5 ? 60 : 40;

    return SizedBox.expand(
      key: const Key('voting.allVotesSubmitted'),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? _) {
          final double t = _controller.value;
          final int shown = _votesShown(t);
          final double result =
              AppMotion.pop.transform(((t - _resultAt) / 0.14).clamp(0.0, 1.0));
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.screen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text('THE VOTES ARE IN', style: AppText.display34),
                  const SizedBox(height: AppSpace.x6),
                  for (final int seat in seats)
                    _TallyRow(
                      seat: seat,
                      name: truncateDisplayName(players[seat].name),
                      votes: widget.tally[players[seat].id]!,
                      shown: shown,
                      base: base,
                      isTop: widget.tally[players[seat].id] == most,
                      result: result,
                    ),
                  const SizedBox(height: AppSpace.x3),
                  Opacity(
                    opacity: result.clamp(0.0, 1.0),
                    child: Text(
                      leaders > 1
                          ? 'Tied for the third time.'
                          : 'The table has spoken.',
                      style: AppText.strong17,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TallyRow extends StatelessWidget {
  const _TallyRow({
    required this.seat,
    required this.name,
    required this.votes,
    required this.shown,
    required this.base,
    required this.isTop,
    required this.result,
  });

  final int seat;
  final String name;
  final int votes;

  /// Votes landed so far, for every row.
  final int shown;
  final double base;
  final bool isTop;

  /// 0 while counting, 1 once the result is out.
  final double result;

  @override
  Widget build(BuildContext context) {
    final int count = math.min(votes, shown);
    final double r = result.clamp(0.0, 1.0);
    final double grow = isTop ? result : 0;
    return Opacity(
      opacity: isTop ? 1 : 1 - r * 0.35,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpace.x2),
        padding: EdgeInsets.all(8 + 6 * grow.clamp(0.0, 1.0)),
        decoration: BoxDecoration(
          color:
              Color.lerp(Colors.transparent, AppColors.butter, isTop ? r : 0),
          borderRadius: BorderRadius.circular(60),
        ),
        child: Row(
          children: <Widget>[
            Token(seat: seat, size: base * (1 + 0.45 * grow)),
            const SizedBox(width: AppSpace.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  isTop && r > 0.5
                      ? Text(name.toUpperCase(), style: AppText.title24)
                      : Text(name, style: AppText.strong17),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: <Widget>[
                      for (int i = 0; i < votes; i++)
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < count ? AppColors.ink : null,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.x2),
            Text('$count', style: AppText.display34),
            const SizedBox(width: AppSpace.x3),
          ],
        ),
      ),
    );
  }
}

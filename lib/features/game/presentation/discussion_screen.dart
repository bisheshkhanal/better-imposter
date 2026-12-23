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
import 'package:better_imposter/core/widgets/panel.dart';
import 'package:better_imposter/core/widgets/phase_header.dart';
import 'package:better_imposter/core/widgets/primary_button.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Discussion screen with timer, rotating speaker and private vote handoff.
///
/// The phone lies on the table here, so the clock is a disc big enough to read
/// from the far side, and the whole screen changes colour near the end.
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
    // Nobody watches the clock mid-argument, so buzz when it runs out.
    ref.listen<int>(
      gameProvider.select((GameState state) => state.remainingSeconds),
      (int? previous, int next) {
        final phase = ref.read(gameProvider).phase;
        if (next == 0 && phase == GamePhase.discussion) {
          HapticFeedback.heavyImpact();
        }
      },
    );
    final bool closing =
        gameState.config.timerEnabled && gameState.remainingSeconds < 30;
    return ConfirmQuitScope(
      child: KeepAwake(
        child: FieldScaffold(
          field: closing ? AppField.alarm : AppField.talk,
          backdrop: RingBackdrop(
            center: const Alignment(0, -0.45),
            slip:
                gameState.config.timerEnabled && gameState.remainingSeconds <= 0
                    ? kSlip
                    : 0,
          ),
          child: gameState.players.isEmpty
              ? _buildNoGameState()
              : _buildGameContent(context, gameState),
        ),
      ),
    );
  }

  Widget _buildNoGameState() {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'DISCUSSION',
              key: const Key('discussion.title'),
              style: AppText.display34,
            ),
            const SizedBox(height: AppSpace.x3),
            const Text('No game in progress'),
          ],
        ),
      ),
    );
  }

  Widget _buildGameContent(BuildContext context, GameState gameState) {
    final currentPlayer = gameState.players[gameState.currentTurnIndex];
    final isFirstTurn = !_hasAdvancedTurn &&
        gameState.currentTurnIndex == gameState.firstTurnIndex;
    final bool hasTimer = gameState.config.timerEnabled;
    final Size screen = MediaQuery.sizeOf(context);
    final bool sideBySide = screen.height < 480 && screen.width >= 600;
    final Widget timer = _TimerDisc(
      gameState: gameState,
      onTap: gameState.remainingSeconds > 0 ? _toggleTimer : null,
    );
    final Widget speaker = _Speaker(
      seat: gameState.currentTurnIndex,
      total: gameState.players.length,
      name: truncateDisplayName(currentPlayer.name),
      isFirst: isFirstTurn,
      large: !hasTimer,
    );

    return Column(
      key: const Key('discussion.title'),
      children: <Widget>[
        Expanded(
          child: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              child: ResponsiveFrame(
                shrinkWrap: true,
                maxWidth: sideBySide ? 720 : AppSpace.maxContentWidth,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screen,
                      AppSpace.x1, AppSpace.screen, AppSpace.x6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      PhaseHeader(
                        'Discussion',
                        actions: <Widget>[
                          IconButton(
                            key: const Key('discussion.pauseTimer'),
                            tooltip: gameState.isTimerPaused
                                ? 'Resume timer'
                                : 'Pause timer',
                            onPressed:
                                hasTimer && gameState.remainingSeconds > 0
                                    ? _toggleTimer
                                    : null,
                            icon: Icon(
                              gameState.isTimerPaused
                                  ? Icons.play_arrow
                                  : Icons.pause,
                              size: 28,
                            ),
                          ),
                          const QuitButton(),
                        ],
                      ),
                      if (hasTimer && sideBySide)
                        Row(
                          children: <Widget>[
                            Expanded(child: timer),
                            const SizedBox(width: AppSpace.x6),
                            Expanded(child: speaker),
                          ],
                        )
                      else ...<Widget>[
                        if (hasTimer) ...<Widget>[
                          const SizedBox(height: AppSpace.x2),
                          timer,
                        ],
                        const SizedBox(height: AppSpace.x5),
                        speaker,
                      ],
                      const SizedBox(height: AppSpace.x6),
                      _TurnOrder(gameState: gameState),
                      const SizedBox(height: AppSpace.x3),
                      if (_isWordRevealed)
                        Panel(
                          child: Column(
                            children: <Widget>[
                              Text('The word is', style: AppText.strong15),
                              const SizedBox(height: AppSpace.x1),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  gameState.secretWord.word.toUpperCase(),
                                  style: AppText.display34,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Center(
                          child: TextButton.icon(
                            key: const Key('discussion.revealWord'),
                            onPressed: () =>
                                _showRevealConfirmation(context, gameState),
                            icon:
                                const Icon(Icons.visibility_outlined, size: 22),
                            label: const Text('Show everyone the word'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        _BottomActions(onNext: _handleNextTurn, onVote: _handleStartVoting),
      ],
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
      builder: (BuildContext dialogContext) => FieldTheme(
        field: AppField.sheet,
        child: AlertDialog(
          scrollable: true,
          title: const Text('SHOW THE WORD?'),
          content: const Text(
            'Everyone at the table will see it, the imposter too. You cannot take it back.',
          ),
          actions: <Widget>[
            PrimaryButton(
              buttonKey: const Key('discussion.revealCancel'),
              label: 'Keep it secret',
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            const SizedBox(height: AppSpace.x2),
            SecondaryButton(
              buttonKey: const Key('discussion.revealConfirm'),
              label: 'Show it',
              onPressed: () {
                Navigator.of(dialogContext).pop();
                setState(() => _isWordRevealed = true);
              },
            ),
          ],
        ),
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

/// The clock: a disc that empties clockwise, with the time printed over it.
class _TimerDisc extends StatelessWidget {
  const _TimerDisc({required this.gameState, required this.onTap});

  final GameState gameState;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppField f = AppField.of(context);
    final Size screen = MediaQuery.sizeOf(context);
    final double size =
        math.min(screen.width * 0.72, screen.height * 0.34).clamp(170, 300);
    final int seconds = gameState.remainingSeconds;
    final bool isTimeUp = seconds <= 0;
    final int total = gameState.config.timerSeconds;
    final double fraction =
        total > 0 ? (seconds / total).clamp(0.0, 1.0).toDouble() : 0;
    final String time = '${(seconds ~/ 60).toString().padLeft(2, '0')}'
        ':${(seconds % 60).toString().padLeft(2, '0')}';
    final String note = isTimeUp
        ? 'Keep talking, or vote'
        : gameState.isTimerPaused
            ? 'Paused'
            : seconds < 30
                ? 'Last seconds'
                : 'Tap to pause';

    return GestureDetector(
      key: const Key('discussion.timer'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: fraction),
              duration:
                  AppMotion.of(context, const Duration(milliseconds: 300)),
              builder: (BuildContext context, double value, Widget? _) =>
                  CustomPaint(
                size: Size.square(size),
                painter: _PiePainter(value, AppColors.butter, f.panel),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    isTimeUp ? 'TIME’S UP' : time,
                    style: isTimeUp
                        ? AppText.display48
                        : AppText.display.copyWith(fontSize: 84),
                  ),
                  Text(note, style: AppText.strong17),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PiePainter extends CustomPainter {
  const _PiePainter(this.fraction, this.fill, this.empty);

  final double fraction;
  final Color fill;
  final Color empty;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect r = Offset.zero & size;
    canvas.drawOval(r, Paint()..color = empty);
    // What is gone opens clockwise from the top.
    canvas.drawArc(
      r,
      -math.pi / 2 + (1 - fraction) * math.pi * 2,
      fraction * math.pi * 2,
      true,
      Paint()..color = fill,
    );
  }

  @override
  bool shouldRepaint(_PiePainter old) =>
      old.fraction != fraction || old.fill != fill || old.empty != empty;
}

/// Whose turn it is. Takes over the screen when there is no timer.
class _Speaker extends StatelessWidget {
  const _Speaker({
    required this.seat,
    required this.total,
    required this.name,
    required this.isFirst,
    required this.large,
  });

  final int seat;
  final int total;
  final String name;
  final bool isFirst;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final AppField f = AppField.of(context);
    final Widget label = Wrap(
      spacing: AppSpace.x2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text('Speaker ${seat + 1} of $total', style: AppText.strong17),
        if (isFirst)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: f.action,
              borderRadius: AppRadii.control,
            ),
            child: Text(
              'Goes first',
              style: AppText.strong15.copyWith(color: f.onAction),
            ),
          ),
      ],
    );
    final Widget nameText = FitName(
      name,
      textKey: const Key('discussion.turnLabel'),
      height: large ? 84 : 64,
      alignment: large ? Alignment.center : Alignment.centerLeft,
    );

    if (large) {
      final double size =
          (MediaQuery.sizeOf(context).height * 0.28).clamp(120, 240);
      return Column(
        children: <Widget>[
          Token(seat: seat, size: size),
          const SizedBox(height: AppSpace.x4),
          label,
          nameText,
        ],
      );
    }
    return Row(
      children: <Widget>[
        Token(seat: seat, size: 88),
        const SizedBox(width: AppSpace.x4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[label, nameText],
          ),
        ),
      ],
    );
  }
}

/// Everyone in speaking order, the current speaker underlined and enlarged.
class _TurnOrder extends StatelessWidget {
  const _TurnOrder({required this.gameState});

  final GameState gameState;

  @override
  Widget build(BuildContext context) {
    final AppField f = AppField.of(context);
    return Semantics(
      label: 'Turn order',
      child: Wrap(
        key: const Key('discussion.turnOrder'),
        alignment: WrapAlignment.center,
        spacing: AppSpace.x2,
        runSpacing: AppSpace.x2,
        children: <Widget>[
          for (int i = 0; i < gameState.players.length; i++)
            Container(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
              decoration: BoxDecoration(
                color: i == gameState.currentTurnIndex ? f.action : f.panel,
                borderRadius: AppRadii.control,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Token(seat: i, size: 26),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      truncateDisplayName(gameState.players[i].name),
                      style: AppText.strong15.copyWith(
                        color:
                            i == gameState.currentTurnIndex ? f.onAction : f.on,
                      ),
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

/// "Next speaker" gets the yellow button: it is tapped every turn, while
/// starting the vote happens once and cannot be undone.
class _BottomActions extends StatelessWidget {
  const _BottomActions({required this.onNext, required this.onVote});

  final VoidCallback onNext;
  final VoidCallback onVote;

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.sizeOf(context);
    final Widget next = PrimaryButton(
      buttonKey: const Key('discussion.nextTurn'),
      label: 'Next speaker',
      onPressed: onNext,
    );
    final Widget vote = SecondaryButton(
      buttonKey: const Key('discussion.startVoting'),
      label: 'Start the vote',
      onPressed: onVote,
    );
    return ActionBar(
      child: screen.height < 480
          ? Row(
              children: <Widget>[
                Expanded(child: next),
                const SizedBox(width: AppSpace.x3),
                Expanded(child: vote),
              ],
            )
          : Column(
              children: <Widget>[
                next,
                const SizedBox(height: AppSpace.x2),
                vote,
              ],
            ),
    );
  }
}

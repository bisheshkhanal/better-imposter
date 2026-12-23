import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/art/rings.dart';
import 'package:better_imposter/core/art/token.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';
import 'package:better_imposter/core/widgets/field_scaffold.dart';
import 'package:better_imposter/core/widgets/fit_name.dart';
import 'package:better_imposter/core/widgets/keep_awake.dart';
import 'package:better_imposter/core/widgets/phase_header.dart';
import 'package:better_imposter/core/widgets/primary_button.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/game/presentation/widgets/secret_disc.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Word reveal screen. Each player presses and holds their disc to read
/// their role and lets go to hide it.
///
/// The next-player action appears only after at least one hold and release.
/// Passing on resets the disc for the next player. Nothing that differs between
/// roles may be visible, audible or felt beyond reading distance; see
/// [SecretDisc]. Wrapped in
/// [ConfirmQuitScope] to prevent accidental back navigation.
class RevealScreen extends ConsumerStatefulWidget {
  const RevealScreen({super.key});

  @override
  ConsumerState<RevealScreen> createState() => _RevealScreenState();
}

class _RevealScreenState extends ConsumerState<RevealScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  /// 0 = closed disc, 1 = fully open.
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: AppDurations.open,
  );

  /// A pointer (or the screen reader toggle) is currently holding the disc.
  bool _held = false;

  /// The player has held and released at least once.
  bool _hasRead = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _open.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    // Rotation or resize: hide immediately so bystanders see nothing.
    if (_held) _release();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _held) _release();
  }

  void _press() {
    if (_held) return;
    HapticFeedback.mediumImpact();
    setState(() => _held = true);
    _animateOpen(1);
  }

  void _release() {
    if (!_held) return;
    setState(() {
      _held = false;
      _hasRead = true;
    });
    _animateOpen(0);
  }

  void _animateOpen(double target) {
    if (AppMotion.reduced(context)) {
      _open.value = target;
    } else {
      _open.animateTo(target, curve: AppMotion.open);
    }
  }

  void _handleNextPlayer() {
    final gameState = ref.read(gameProvider);
    final isLastPlayer =
        gameState.currentPlayerIndex >= gameState.players.length - 1;

    ref.read(gameProvider.notifier).advanceReveal();
    if (isLastPlayer) {
      context.go(AppRoutes.discussion);
    } else {
      // Fresh disc for the next player.
      _open.value = 0;
      setState(() {
        _held = false;
        _hasRead = false;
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
      child: KeepAwake(
        child: FieldScaffold(
          field: AppField.hidden,
          backdrop: const RingBackdrop(center: Alignment(0, 0.15)),
          child: SafeArea(
            child: currentPlayer == null
                ? _buildNoGameState(context)
                : _buildGameContent(context, gameState, currentPlayer),
          ),
        ),
      ),
    );
  }

  Widget _buildNoGameState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            'REVEAL',
            key: const Key('reveal.title'),
            style: AppText.display34,
          ),
          const SizedBox(height: AppSpace.x4),
          Text(
            'No game in progress',
            style: AppText.body17.copyWith(color: AppField.hidden.muted),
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
    final int total = gameState.players.length;
    final int index = gameState.currentPlayerIndex;
    final String? nextName = index >= total - 1
        ? null
        : truncateDisplayName(gameState.players[index + 1].name);
    final double textScale = MediaQuery.textScalerOf(context).scale(10) / 10;

    final Widget header = PhaseHeader(
      'Player ${index + 1} of $total',
      actions: const <Widget>[QuitButton()],
    );

    // Short screens (small phones, landscape) scroll instead of overflowing.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final bool landscape =
            box.maxWidth > box.maxHeight && box.maxHeight < 560;
        final double width =
            math.min(box.maxWidth, landscape ? 760 : AppSpace.maxContentWidth);

        // The disc takes whatever height the text leaves over.
        final double around = landscape ? 88 : 216 + 92 * textScale;
        final double discSize = (box.maxHeight - around)
            .clamp(200.0, landscape ? 280.0 : math.min(width - 40, 380.0));

        final Widget disc = Center(
          child: _buildDisc(context, gameState, currentPlayer, discSize),
        );
        final Widget name = _buildName(currentPlayer);
        final Widget action = _buildAction(nextName);

        return SingleChildScrollView(
          child: ResponsiveFrame(
            shrinkWrap: true,
            maxWidth: width,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpace.screen, AppSpace.x1, AppSpace.screen, AppSpace.x4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    header,
                    if (landscape)
                      Row(
                        children: <Widget>[
                          disc,
                          const SizedBox(width: AppSpace.x10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                _TokenRow(total: total, current: index),
                                const SizedBox(height: AppSpace.x4),
                                name,
                                const SizedBox(height: AppSpace.x4),
                                action,
                              ],
                            ),
                          ),
                        ],
                      )
                    else ...<Widget>[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _TokenRow(total: total, current: index),
                          const SizedBox(height: AppSpace.x4),
                          name,
                        ],
                      ),
                      Padding(
                        padding:
                            const EdgeInsets.symmetric(vertical: AppSpace.x3),
                        child: disc,
                      ),
                      action,
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildName(Player player) {
    return Column(
      children: <Widget>[
        Text(
          'For your eyes only',
          style: AppText.body17.copyWith(color: AppField.hidden.muted),
        ),
        FitName(truncateDisplayName(player.name)),
      ],
    );
  }

  /// The instruction, replaced by the pass-on button once the disc was read.
  Widget _buildAction(String? nextName) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Center(
        heightFactor: 1,
        child: _hasRead && !_held
            ? PrimaryButton(
                buttonKey: const Key('reveal.nextPlayer'),
                label:
                    nextName == null ? 'Start discussion' : 'Pass to $nextName',
                onPressed: _handleNextPlayer,
              )
            : Text(
                _held
                    ? 'Let go to hide it'
                    : 'Press and hold your disc.\nNobody else looks.',
                textAlign: TextAlign.center,
                style: AppText.body17,
              ),
      ),
    );
  }

  Widget _buildDisc(
    BuildContext context,
    GameState gameState,
    Player currentPlayer,
    double size,
  ) {
    // Hold detection: a raw Listener reacts on pointer down with no
    // gesture-arena delay, which a long-press recognizer would add.
    return Semantics(
      container: true,
      label: 'Press and hold to reveal your role',
      hint: _held ? 'Long press again to hide' : null,
      onLongPress: () => _held ? _release() : _press(),
      child: Listener(
        key: const Key('reveal.tapCard'),
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _press(),
        onPointerUp: (_) => _release(),
        onPointerCancel: (_) => _release(),
        child: SecretDisc(
          seat: gameState.currentPlayerIndex,
          size: size,
          open: _open,
          imposter: currentPlayer.isImposter,
          secretBuilder: (_) => _buildSecret(gameState, currentPlayer, size),
        ),
      ),
    );
  }

  /// Both roles fill the same block: a lead-in, one big word, one small line.
  Widget _buildSecret(GameState gameState, Player player, double size) {
    final bool imposter = player.isImposter;
    final bool showHint = imposter &&
        gameState.config.hintEnabled &&
        gameState.secretWord.hint.isNotEmpty;
    final String? category = _onlyCategory(gameState);
    final TextStyle small = AppText.strong17.copyWith(color: AppColors.ink);
    // Each line scales on its own, so a long word does not shrink the rest.
    Widget fit(int flex, Widget child) => Flexible(
          flex: flex,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
        );

    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            size * 0.12, size * 0.13, size * 0.12, size * 0.3),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              fit(1,
                  Text(imposter ? 'You are the' : 'The word is', style: small)),
              fit(
                3,
                Text(
                  imposter
                      ? 'IMPOSTER'
                      : (player.assignedWord?.word ?? '').toUpperCase(),
                  key: imposter
                      ? const Key('reveal.imposterText')
                      : const Key('reveal.wordText'),
                  style: AppText.display48.copyWith(color: AppColors.ink),
                ),
              ),
              fit(
                1,
                showHint
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text('Hint:', style: small),
                          const SizedBox(width: 6),
                          Text(
                            gameState.secretWord.hint.toUpperCase(),
                            key: const Key('reveal.hint'),
                            style: small,
                          ),
                        ],
                      )
                    : Text(
                        imposter
                            ? 'Act natural'
                            : category == null
                                ? 'Keep it to yourself'
                                : 'from $category',
                        style: small,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The pool merges categories, so name one only when it is unambiguous.
  String? _onlyCategory(GameState gameState) {
    final List<String> ids = gameState.config.selectedCategoryIds;
    if (ids.length != 1 || gameState.config.customWords.isNotEmpty) return null;
    for (final CategoryMeta meta in kAllCategories) {
      if (meta.id == ids.first) return meta.displayName;
    }
    return null;
  }
}

/// One small token per player. Seats still waiting are empty.
class _TokenRow extends StatelessWidget {
  const _TokenRow({required this.total, required this.current});

  final int total;
  final int current;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: 30,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            for (int i = 0; i < total; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: i > current
                    ? const EmptySeat(size: 18)
                    : Token(seat: i, size: i == current ? 30 : 18),
              ),
          ],
        ),
      ),
    );
  }
}

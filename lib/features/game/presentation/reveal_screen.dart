import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';
import 'package:better_imposter/core/widgets/mono_counter.dart';
import 'package:better_imposter/core/widgets/paper_card.dart';
import 'package:better_imposter/core/widgets/primary_button.dart';
import 'package:better_imposter/core/widgets/redaction_bar.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';
import 'package:better_imposter/core/widgets/stamp.dart';
import 'package:better_imposter/features/game/models/game_state.dart';
import 'package:better_imposter/features/game/models/player.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Height of the redacted secret area on the dossier card.
const double _kSecretHeight = 160;

/// Word reveal screen. Each player presses and holds the dossier card to read
/// their role and releases to hide it.
///
/// The next-player action appears only after at least one hold and release.
/// Passing on resets the card for the next player. Wrapped in
/// [ConfirmQuitScope] to prevent accidental back navigation.
class RevealScreen extends ConsumerStatefulWidget {
  const RevealScreen({super.key});

  @override
  ConsumerState<RevealScreen> createState() => _RevealScreenState();
}

class _RevealScreenState extends ConsumerState<RevealScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  /// 0 = redaction bar covering the secret, 1 = fully lifted.
  late final AnimationController _lift = AnimationController(
    vsync: this,
    duration: AppDurations.redactionLift,
  );

  /// A pointer (or the screen reader toggle) is currently holding the card.
  bool _held = false;

  /// The player has held and released at least once.
  bool _hasRead = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enableWakeLock();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lift.dispose();
    _disableWakeLock();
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

  Future<void> _enableWakeLock() async {
    // Graceful failure: wakelock is optional, don't crash if unavailable
    try {
      await WakelockPlus.enable();
    } catch (_) {
      // Wakelock not available on this platform or failed to enable.
      // Continue without wakelock. Not a critical error.
    }
  }

  Future<void> _disableWakeLock() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {
      // Ignore failures on disable.
    }
  }

  void _press() {
    if (_held) return;
    HapticFeedback.mediumImpact();
    setState(() => _held = true);
    _animateLift(1);
  }

  void _release() {
    if (!_held) return;
    setState(() {
      _held = false;
      _hasRead = true;
    });
    _animateLift(0);
  }

  void _animateLift(double target) {
    if (AppMotion.reduced(context)) {
      _lift.value = target;
    } else {
      _lift.animateTo(target, curve: AppMotion.lift);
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
      // Fresh card for the next player.
      _lift.value = 0;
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
      child: Scaffold(
        body: SafeArea(
          child: ResponsiveFrame(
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
            'Reveal',
            key: const Key('reveal.title'),
            style: AppText.display40,
          ),
          const SizedBox(height: AppSpace.x4),
          Text(
            'No game in progress',
            style: AppText.body14.copyWith(color: AppColors.fog),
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
    final total = gameState.players.length;
    final index = gameState.currentPlayerIndex;
    final isLast = index >= total - 1;
    final nextName =
        isLast ? null : truncateDisplayName(gameState.players[index + 1].name);

    // Short screens (small phones, landscape) scroll instead of overflowing.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) =>
          SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
              child: _buildColumn(
                  context, gameState, currentPlayer, total, index, nextName)),
        ),
      ),
    );
  }

  Widget _buildColumn(
    BuildContext context,
    GameState gameState,
    Player currentPlayer,
    int total,
    int index,
    String? nextName,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.x4,
        AppSpace.screen,
        AppSpace.x5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          MonoCounter(
            'Suspect ${index + 1} of $total',
            size: 13,
            color: AppColors.bone,
          ),
          const SizedBox(height: AppSpace.x3),
          _ProgressSegments(total: total, current: index),
          const Spacer(flex: 1),
          _buildDossier(context, gameState, currentPlayer),
          const SizedBox(height: AppSpace.x6),
          Center(
            child: Text(
              'PRESS AND HOLD TO READ.\nNOBODY ELSE LOOKS.',
              textAlign: TextAlign.center,
              style: AppText.label12,
            ),
          ),
          const Spacer(flex: 1),
          SizedBox(
            height: 56,
            child: _hasRead && !_held
                ? PrimaryButton(
                    buttonKey: const Key('reveal.nextPlayer'),
                    label: nextName == null
                        ? 'Start discussion'
                        : 'Pass to $nextName',
                    onPressed: _handleNextPlayer,
                  )
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildDossier(
    BuildContext context,
    GameState gameState,
    Player currentPlayer,
  ) {
    final displayName = truncateDisplayName(currentPlayer.name).toUpperCase();
    final nameStyle = displayName.length <= 10
        ? AppText.display72.copyWith(fontSize: 64, color: AppColors.paperInk)
        : displayName.length <= 18
            ? AppText.display56.copyWith(color: AppColors.paperInk)
            : AppText.display40.copyWith(color: AppColors.paperInk);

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
        child: PaperCard(
          rotation: -1.5,
          tab: 'Eyes only',
          padding: const EdgeInsets.fromLTRB(
            AppSpace.x6,
            AppSpace.x6,
            AppSpace.x6,
            AppSpace.x6,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'SUBJECT',
                style: AppText.label11.copyWith(
                  color: AppColors.paperInk.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: AppSpace.x1),
              Text(
                displayName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: nameStyle,
              ),
              const SizedBox(height: AppSpace.x4),
              const Divider(height: 1, thickness: 2, color: AppColors.paperInk),
              const SizedBox(height: AppSpace.x4),
              SizedBox(
                height: _kSecretHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    // The secret exists in the tree only while visible.
                    AnimatedBuilder(
                      animation: _lift,
                      builder: (BuildContext context, Widget? _) {
                        if (_lift.value == 0) return const SizedBox.shrink();
                        return _buildSecret(gameState, currentPlayer);
                      },
                    ),
                    RedactionBar.driven(
                      progress: _lift,
                      height: _kSecretHeight,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(Icons.fingerprint,
                              size: 32, color: AppColors.fog),
                          const SizedBox(height: AppSpace.x2),
                          Text('HOLD TO READ', style: AppText.label12),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecret(GameState gameState, Player currentPlayer) {
    return Semantics(
      liveRegion: true,
      child: currentPlayer.isImposter
          ? _buildImposterContent(gameState)
          : _buildCrewContent(gameState, currentPlayer),
    );
  }

  Widget _buildCrewContent(GameState gameState, Player currentPlayer) {
    final ids = gameState.config.selectedCategoryIds;
    // The pool merges categories, so name one only when it is unambiguous.
    String? category;
    if (ids.length == 1 && gameState.config.customWords.isEmpty) {
      for (final meta in kAllCategories) {
        if (meta.id == ids.first) category = meta.displayName;
      }
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          category == null ? 'THE WORD' : 'CATEGORY: ${category.toUpperCase()}',
          style: AppText.label12.copyWith(
            color: AppColors.paperInk.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: AppSpace.x2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            (currentPlayer.assignedWord?.word ?? '').toUpperCase(),
            key: const Key('reveal.wordText'),
            style: AppText.display72.copyWith(color: AppColors.paperInk),
          ),
        ),
      ],
    );
  }

  Widget _buildImposterContent(GameState gameState) {
    final showHint =
        gameState.config.hintEnabled && gameState.secretWord.hint.isNotEmpty;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Stamp(
            'Imposter',
            key: Key('reveal.imposterText'),
            fontSize: 44,
          ),
          if (showHint) ...<Widget>[
            const SizedBox(height: AppSpace.x4),
            Text(
              'HINT',
              style: AppText.label12.copyWith(
                color: AppColors.paperInk.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: AppSpace.x1),
            Text(
              gameState.secretWord.hint.toUpperCase(),
              key: const Key('reveal.hint'),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.display32.copyWith(color: AppColors.paperInk),
            ),
          ],
        ],
      ),
    );
  }
}

/// Thin segmented progress bar. Past suspects are bone, the current one is
/// signal red, the rest are hairline.
class _ProgressSegments extends StatelessWidget {
  const _ProgressSegments({required this.total, required this.current});

  final int total;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Suspect ${current + 1} of $total',
      excludeSemantics: true,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < total; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: SizedBox(
                height: 3,
                child: ColoredBox(
                  color: i < current
                      ? AppColors.bone
                      : i == current
                          ? AppColors.signal
                          : AppColors.line,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

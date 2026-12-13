import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/mono_counter.dart';
import 'package:better_imposter/core/widgets/primary_button.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';
import 'package:better_imposter/core/widgets/section_label.dart';
import 'package:better_imposter/core/widgets/suspect_chip.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Timer duration presets shown as chips.
const List<int> _kTimerPresets = <int>[60, 120, 180, 300, 600];

/// Setup screen ("Briefing"), the home screen of Better Imposter.
///
/// Players configure the round here: suspects, files (categories), rules and
/// custom words, then start from the sticky bottom bar.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({
    super.key,
    this.enablePulseAnimation = true,
  });

  /// Kept for API compatibility with routes and tests. The Case File design
  /// has no looping animation, so this flag is a no-op.
  final bool enablePulseAnimation;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  /// One [TextEditingController] per player field, kept in sync with
  /// provider state.
  final List<TextEditingController> _controllers = <TextEditingController>[];
  bool _isStarting = false;
  List<String>? _lastSyncedNames;
  bool _customTimerSelected = false;
  String? _customTimerError;
  late final TextEditingController _customTimerController;

  @override
  void initState() {
    super.initState();
    _customTimerController = TextEditingController();
    // Create the game provider now so its repository starts preloading the
    // word files while players type names.
    ref.read(gameProvider);
  }

  @override
  void dispose() {
    _customTimerController.dispose();
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  /// Ensure we have one controller per player in state.
  void _syncControllers(List<String> playerNames) {
    while (_controllers.length < playerNames.length) {
      final index = _controllers.length;
      _controllers.add(
        TextEditingController(text: playerNames[index]),
      );
    }
    while (_controllers.length > playerNames.length) {
      _controllers.removeLast().dispose();
    }

    final last = _lastSyncedNames;
    final changed = last == null || !_listEquals(last, playerNames);
    if (changed) {
      for (int i = 0; i < playerNames.length; i++) {
        if (_controllers[i].text != playerNames[i]) {
          _controllers[i].text = playerNames[i];
        }
      }
      _lastSyncedNames = List<String>.from(playerNames);
    }
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<void> _startGame() async {
    final notifier = ref.read(setupProvider.notifier);
    notifier.validateAndSetOptionsError();
    if (!notifier.canStartGame()) return;
    final config = notifier.buildGameConfig();
    setState(() => _isStarting = true);
    try {
      await ref.read(gameProvider.notifier).startGame(config);
      if (mounted) {
        context.go(AppRoutes.reveal);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not start the game. Check your word sources and try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isStarting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(setupProvider);
    final notifier = ref.read(setupProvider.notifier);

    _syncControllers(state.playerNames);

    final canRemove = state.playerNames.length > kMinPlayers;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final namedCount =
        state.playerNames.where((String n) => n.trim().isNotEmpty).length;
    final fileCount = state.selectedCategoryIds.length;
    final allSelected = fileCount == kAllCategories.length;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Expanded(
              child: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                behavior: HitTestBehavior.translucent,
                child: ResponsiveFrame(
                  // A Column in a scroll view (not a lazy ListView) keeps every
                  // control in the tree, which the 25 file chips and tests
                  // rely on.
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.screen,
                      AppSpace.x2,
                      AppSpace.screen,
                      AppSpace.x8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const _Header(),
                        const SizedBox(height: AppSpace.x8),

                        // 01 Suspects
                        SectionLabel(
                          'Suspects',
                          index: '01',
                          meta: '${state.playerNames.length}/$kMaxPlayers',
                        ),
                        const SizedBox(height: AppSpace.x3),
                        ...List<Widget>.generate(state.playerNames.length,
                            (int index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppSpace.x2),
                            child: _SuspectRow(
                              key: ValueKey('player_field_$index'),
                              controller: _controllers[index],
                              index: index,
                              canRemove: canRemove,
                              onChanged: (String value) =>
                                  notifier.updatePlayerName(index, value),
                              onRemove: () => notifier.removePlayer(index),
                            ),
                          );
                        }),
                        Wrap(
                          spacing: AppSpace.x1,
                          runSpacing: 0,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            TextButton.icon(
                              key: const Key('setup.addPlayer'),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('ADD SUSPECT'),
                              onPressed: state.playerNames.length < kMaxPlayers
                                  ? () => notifier.addPlayer()
                                  : null,
                            ),
                            TextButton(
                              key: const Key('setup.validatePlayers'),
                              style: _quietAction,
                              onPressed: notifier.validatePlayers,
                              child: const Text('CHECK NAMES'),
                            ),
                            TextButton(
                              key: const Key('setup.clearPlayers'),
                              style: _quietAction,
                              onPressed: notifier.clearPlayers,
                              child: const Text('CLEAR'),
                            ),
                          ],
                        ),
                        if (state.validationError != null)
                          _ErrorText(
                            state.validationError!,
                            key: const Key('setup.players.error'),
                          ),

                        const SizedBox(height: AppSpace.x8),

                        // 02 Files
                        SectionLabel(
                          'Files',
                          index: '02',
                          meta: '$fileCount selected',
                        ),
                        const SizedBox(height: AppSpace.x3),
                        Wrap(
                          spacing: AppSpace.x2,
                          runSpacing: AppSpace.x2,
                          children: <Widget>[
                            SuspectChip(
                              key: const Key('categories.all'),
                              label: 'All files',
                              selected: allSelected,
                              onTap: () => notifier.toggleAllCategories(),
                            ),
                            for (final cat in kAllCategories)
                              SuspectChip(
                                key: Key('categories.card.${cat.id}'),
                                label: cat.displayName,
                                selected:
                                    state.selectedCategoryIds.contains(cat.id),
                                onTap: () => notifier.toggleCategory(cat.id),
                              ),
                          ],
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            key: const Key('setup.validateCategories'),
                            style: _quietAction,
                            onPressed: notifier.validateCategories,
                            child: const Text('CHECK FILES'),
                          ),
                        ),
                        if (state.categoryError != null)
                          _ErrorText(
                            state.categoryError!,
                            key: const Key('categories.error'),
                          ),

                        const SizedBox(height: AppSpace.x8),

                        // 03 Rules
                        const SectionLabel('Rules', index: '03'),
                        const SizedBox(height: AppSpace.x3),
                        _buildRules(context, state, notifier),

                        const SizedBox(height: AppSpace.x8),

                        // 04 Your own words
                        SectionLabel(
                          'Your own words',
                          index: '04',
                          meta: 'Optional',
                        ),
                        const SizedBox(height: AppSpace.x3),
                        Text(
                          'Add words to the pool. Need at least $kMinCustomWords if no files are selected.',
                          style: AppText.body14.copyWith(color: AppColors.fog),
                        ),
                        const SizedBox(height: AppSpace.x3),
                        TextField(
                          key: const Key('options.customWords.input'),
                          minLines: 3,
                          maxLines: 5,
                          style: AppText.body16,
                          textCapitalization: TextCapitalization.none,
                          decoration: const InputDecoration(
                            hintText: 'apple, banana, cherry\nor one per line',
                          ),
                          onChanged: (String value) =>
                              notifier.setCustomWordsRaw(value),
                        ),
                        const SizedBox(height: AppSpace.x2),
                        Align(
                          alignment: Alignment.centerRight,
                          child: MonoCounter(
                            '${state.customWords.length} words entered'
                            '${state.customWords.length < kMinCustomWords && state.selectedCategoryIds.isEmpty ? ' (need $kMinCustomWords+)' : ''}',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (!keyboardOpen)
              _BottomBar(
                summary:
                    '$namedCount ${namedCount == 1 ? 'suspect' : 'suspects'}'
                    ' \u00b7 $fileCount ${fileCount == 1 ? 'file' : 'files'}'
                    ' \u00b7 ${state.imposterCount} '
                    '${state.imposterCount == 1 ? 'imposter' : 'imposters'}',
                optionsError: state.optionsError,
                busy: _isStarting,
                onStart: (_isStarting || !notifier.hasValidPlayers())
                    ? null
                    : _startGame,
              ),
          ],
        ),
      ),
    );
  }

  static final ButtonStyle _quietAction = TextButton.styleFrom(
    foregroundColor: AppColors.fog,
    textStyle: AppText.label12.copyWith(fontWeight: FontWeight.w600),
  );

  Widget _buildRules(
    BuildContext context,
    SetupState state,
    SetupNotifier notifier,
  ) {
    final rows = <Widget>[
      // Imposter count
      _RuleRow(
        title: 'Imposters',
        subtitle: 'Up to ${state.maxImposterCount} for this crew',
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _StepButton(
              buttonKey: const Key('options.imposterCount.decrement'),
              icon: Icons.remove,
              tooltip: 'Fewer imposters',
              onPressed: state.imposterCount > 1
                  ? () {
                      HapticFeedback.selectionClick();
                      notifier.setImposterCount(state.imposterCount - 1);
                    }
                  : null,
            ),
            SizedBox(
              width: 48,
              child: Text(
                '${state.imposterCount}',
                key: const Key('options.imposterCount'),
                textAlign: TextAlign.center,
                style: AppText.display40,
              ),
            ),
            _StepButton(
              buttonKey: const Key('options.imposterCount.increment'),
              icon: Icons.add,
              tooltip: 'More imposters',
              onPressed: state.imposterCount < state.maxImposterCount
                  ? () {
                      HapticFeedback.selectionClick();
                      notifier.setImposterCount(state.imposterCount + 1);
                    }
                  : null,
            ),
          ],
        ),
      ),
      // Hints
      _RuleRow(
        title: 'Hint for the imposter',
        subtitle: 'One clue word on their card',
        trailing: Switch(
          key: const Key('options.hintsToggle'),
          value: state.hintEnabled,
          onChanged: (bool value) {
            HapticFeedback.selectionClick();
            notifier.setHintEnabled(value);
          },
        ),
      ),
      // Timer
      _RuleRow(
        title: 'Discussion timer',
        subtitle: state.timerEnabled
            ? 'Discussion keeps going at zero'
            : 'Off. Talk as long as you like',
        trailing: Switch(
          key: const Key('options.timerToggle'),
          value: state.timerEnabled,
          onChanged: (bool value) {
            HapticFeedback.selectionClick();
            notifier.setTimerEnabled(value);
          },
        ),
      ),
    ];

    final customActive =
        _customTimerSelected || !_kTimerPresets.contains(state.timerSeconds);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.ink2,
        borderRadius: AppRadii.cardBorder,
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < rows.length; i++) ...<Widget>[
            if (i > 0) const Divider(height: 1),
            rows[i],
          ],
          if (state.timerEnabled) ...<Widget>[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSpace.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const MonoCounter('Duration'),
                  const SizedBox(height: AppSpace.x3),
                  Wrap(
                    key: const Key('options.timerDuration'),
                    spacing: AppSpace.x2,
                    runSpacing: AppSpace.x2,
                    children: <Widget>[
                      for (final preset in _kTimerPresets)
                        SuspectChip(
                          key: Key('options.timerPreset.$preset'),
                          label: '${preset ~/ 60} min',
                          selected:
                              !customActive && state.timerSeconds == preset,
                          onTap: () {
                            setState(() {
                              _customTimerSelected = false;
                              _customTimerError = null;
                            });
                            notifier.setTimerSeconds(preset);
                          },
                        ),
                      SuspectChip(
                        key: const Key('options.timerPreset.custom'),
                        label: 'Custom',
                        selected: customActive,
                        onTap: () {
                          setState(() {
                            _customTimerSelected = true;
                            _customTimerController.text =
                                state.timerSeconds.toString();
                          });
                        },
                      ),
                    ],
                  ),
                  if (_customTimerSelected) ...<Widget>[
                    const SizedBox(height: AppSpace.x3),
                    TextField(
                      key: const Key('options.timerCustomInput'),
                      controller: _customTimerController,
                      keyboardType: TextInputType.number,
                      style: AppText.body16,
                      decoration: InputDecoration(
                        labelText: 'Custom timer (seconds)',
                        helperText:
                            'Between $kMinTimerSeconds and $kMaxTimerSeconds seconds',
                      ),
                      onChanged: (String value) {
                        final parsed = int.tryParse(value);
                        if (parsed == null ||
                            parsed < kMinTimerSeconds ||
                            parsed > kMaxTimerSeconds) {
                          setState(() {
                            _customTimerError =
                                'Enter a number between $kMinTimerSeconds and $kMaxTimerSeconds';
                          });
                        } else {
                          setState(() {
                            _customTimerError = null;
                          });
                          notifier.setTimerSeconds(parsed);
                        }
                      },
                    ),
                    if (_customTimerError != null)
                      _ErrorText(
                        _customTimerError!,
                        key: const Key('options.timerCustomError'),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Wordmark header with the nav icons.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(child: MonoCounter('Case 001 / Briefing')),
            IconButton(
              key: const Key('setup.howToPlayButton'),
              icon: const Icon(Icons.help_outline),
              tooltip: 'How to play',
              onPressed: () => context.push(AppRoutes.howToPlay),
            ),
            IconButton(
              key: const Key('setup.settingsButton'),
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Settings',
              onPressed: () => context.push(AppRoutes.settings),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.x4),
        Semantics(
          header: true,
          label: 'Better Imposter',
          excludeSemantics: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            // The bar is as wide as the widest word, like a redacted line.
            child: IntrinsicWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'BETTER\nIMPOSTER',
                    key: const Key('setup.title'),
                    style: AppText.display72.copyWith(height: 0.92),
                  ),
                  const SizedBox(height: AppSpace.x3),
                  const SizedBox(
                    height: 10,
                    child: ColoredBox(color: AppColors.signal),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.x4),
        Text(
          'One of you does not know the word. Find them.',
          style: AppText.body16.copyWith(color: AppColors.fog),
        ),
      ],
    );
  }
}

class _SuspectRow extends StatelessWidget {
  const _SuspectRow({
    super.key,
    required this.controller,
    required this.index,
    required this.canRemove,
    required this.onChanged,
    required this.onRemove,
  });

  final TextEditingController controller;
  final int index;
  final bool canRemove;
  final ValueChanged<String> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final label = 'S-${(index + 1).toString().padLeft(2, '0')}';
    return Container(
      decoration: BoxDecoration(
        color: AppColors.ink2,
        borderRadius: AppRadii.cardBorder,
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(left: AppSpace.x4),
            child: SizedBox(
              width: 40,
              child: MonoCounter(label, color: AppColors.signal),
            ),
          ),
          Expanded(
            child: Semantics(
              label: 'Suspect ${index + 1} name',
              child: TextField(
                key: Key('setup.playerNameField.$index'),
                controller: controller,
                style: AppText.body16.copyWith(fontWeight: FontWeight.w500),
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Name',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: AppSpace.x2,
                    vertical: AppSpace.x3,
                  ),
                ),
                onChanged: onChanged,
              ),
            ),
          ),
          IconButton(
            key: Key('setup.removePlayer.$index'),
            icon: Icon(
              Icons.close,
              size: 20,
              color: canRemove ? AppColors.fog : AppColors.line,
            ),
            onPressed: canRemove ? onRemove : null,
            tooltip: 'Remove suspect',
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.x4,
        vertical: AppSpace.x3,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: AppText.body16.copyWith(fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppText.body14.copyWith(color: AppColors.fog),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.x3),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: buttonKey,
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        side: BorderSide(
          color: onPressed == null ? AppColors.ink3 : AppColors.line,
        ),
      ),
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.x2),
      child: Text(
        message,
        style: AppText.body14.copyWith(color: AppColors.signal),
      ),
    );
  }
}

/// Sticky bottom bar: mono summary plus the Start button.
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.summary,
    required this.optionsError,
    required this.busy,
    required this.onStart,
  });

  final String summary;
  final String? optionsError;
  final bool busy;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.ink,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: ResponsiveFrame(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screen,
              AppSpace.x3,
              AppSpace.screen,
              AppSpace.x3,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (optionsError != null) ...<Widget>[
                  Text(
                    optionsError!,
                    key: const Key('setup.optionsError'),
                    style: AppText.body14.copyWith(color: AppColors.signal),
                  ),
                  const SizedBox(height: AppSpace.x2),
                ],
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MonoCounter(summary, color: AppColors.fog),
                  ),
                ),
                const SizedBox(height: AppSpace.x2),
                PrimaryButton(
                  buttonKey: const Key('setup.startGame'),
                  label: 'Start round',
                  busy: busy,
                  onPressed: onStart,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/art/rings.dart';
import 'package:better_imposter/core/art/token.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/action_bar.dart';
import 'package:better_imposter/core/widgets/field_scaffold.dart';
import 'package:better_imposter/core/widgets/panel.dart';
import 'package:better_imposter/core/widgets/pill_chip.dart';
import 'package:better_imposter/core/widgets/primary_button.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';
import 'package:better_imposter/core/widgets/section_header.dart';
import 'package:better_imposter/core/widgets/wordmark.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Timer duration presets shown as chips.
const List<int> _kTimerPresets = <int>[60, 120, 180, 300, 600];

/// Categories in the order people think of them, each with an icon. Presentation
/// only: ids and names come from [kAllCategories].
const List<(String, List<(String, IconData)>)> _kCategoryGroups =
    <(String, List<(String, IconData)>)>[
  (
    'Everyday',
    <(String, IconData)>[
      ('everyday_objects', Icons.chair_outlined),
      ('foods_drinks', Icons.local_pizza_outlined),
      ('kitchen_cooking', Icons.soup_kitchen_outlined),
      ('colors_shapes', Icons.category_outlined),
      ('emotions_feelings', Icons.mood),
      ('hobbies_activities', Icons.sports_handball),
      ('school_education', Icons.school_outlined),
      ('occupations', Icons.work_outline),
    ],
  ),
  (
    'Out in the world',
    <(String, IconData)>[
      ('animals', Icons.pets),
      ('weather_nature', Icons.grass),
      ('countries_cities', Icons.public),
      ('transportation', Icons.train_outlined),
      ('sports', Icons.sports_soccer),
      ('science_technology', Icons.science_outlined),
    ],
  ),
  (
    'Pop culture',
    <(String, IconData)>[
      ('movies_tv', Icons.movie_outlined),
      ('music_bands', Icons.music_note),
      ('video_games', Icons.sports_esports_outlined),
      ('famous_people', Icons.star_border),
      ('internet_culture', Icons.alternate_email),
      ('brands_logos', Icons.sell_outlined),
    ],
  ),
  (
    'Heroes and legends',
    <(String, IconData)>[
      ('superheroes', Icons.bolt),
      ('mythology', Icons.account_balance_outlined),
      ('harry_potter', Icons.auto_fix_high),
      ('one_piece', Icons.sailing_outlined),
      ('anime_general', Icons.animation),
    ],
  ),
];

/// Setup, the home screen: who is playing, which words, which rules.
///
/// Every player who joins takes one of ten seats at the top.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({
    super.key,
    this.enablePulseAnimation = true,
  });

  /// Kept for API compatibility with routes and tests. Nothing on this screen
  /// loops, so the flag is a no-op.
  final bool enablePulseAnimation;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  /// One [TextEditingController] per player field, kept in sync with
  /// provider state.
  final List<TextEditingController> _controllers = <TextEditingController>[];

  /// One per player field, so the keyboard's next key can go from name to name.
  /// Default traversal would stop on each row's remove button.
  final List<FocusNode> _nameFocus = <FocusNode>[];
  bool _isStarting = false;
  List<String>? _lastSyncedNames;
  bool _customTimerSelected = false;
  String? _customTimerError;
  late final TextEditingController _customTimerController;
  final TextEditingController _customWordsController = TextEditingController();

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
    _customWordsController.dispose();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final node in _nameFocus) {
      node.dispose();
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
      _nameFocus.add(FocusNode());
    }
    while (_controllers.length > playerNames.length) {
      _controllers.removeLast().dispose();
      _nameFocus.removeLast().dispose();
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
    // Differs only after a restore or Clear; typing updates both at once.
    if (_customWordsController.text != state.customWordsRaw) {
      _customWordsController.text = state.customWordsRaw;
    }

    final canRemove = state.playerNames.length > kMinPlayers;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final namedCount =
        state.playerNames.where((String n) => n.trim().isNotEmpty).length;
    final categoryCount = state.selectedCategoryIds.length;

    final Widget form = _buildForm(context, state, notifier, canRemove);
    final Widget? bottomBar = keyboardOpen
        ? null
        : _BottomBar(
            summary: '$namedCount ${namedCount == 1 ? 'player' : 'players'}, '
                '$categoryCount '
                '${categoryCount == 1 ? 'category' : 'categories'}, '
                '${state.imposterCount} '
                '${state.imposterCount == 1 ? 'imposter' : 'imposters'}',
            optionsError: state.optionsError,
            busy: _isStarting,
            onStart: (_isStarting || !notifier.hasValidPlayers())
                ? null
                : _startGame,
          );

    // A Column in a scroll view (not a lazy ListView) keeps every control in
    // the tree, which the category chips and tests rely on.
    Widget scroll({Widget? hero}) => GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          behavior: HitTestBehavior.translucent,
          child: SingleChildScrollView(
            // The start bar is hidden while typing, so moving on to the rest
            // of the form has to bring it back.
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (hero != null) hero,
                ResponsiveFrame(shrinkWrap: true, child: form),
              ],
            ),
          ),
        );

    final bool wide = MediaQuery.sizeOf(context).width >= AppSpace.wide;
    final int players = state.playerNames.length;
    return FieldScaffold(
      field: AppField.home,
      backdrop: RingBackdrop(
        center: wide ? const Alignment(-0.55, 0.1) : const Alignment(0.95, -1),
        slip: kSlip,
      ),
      child: SafeArea(
        bottom: false,
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(child: _WidePoster(players: players)),
                  SizedBox(
                    width: 540,
                    child: Column(
                      children: <Widget>[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(0, 8, 24, 0),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: _NavIcons(),
                          ),
                        ),
                        Expanded(child: scroll()),
                        if (bottomBar != null) bottomBar,
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                children: <Widget>[
                  Expanded(child: scroll(hero: _Hero(players: players))),
                  if (bottomBar != null) bottomBar,
                ],
              ),
      ),
    );
  }

  Widget _buildForm(
    BuildContext context,
    SetupState state,
    SetupNotifier notifier,
    bool canRemove,
  ) {
    final AppField f = AppField.home;
    final int categoryCount = state.selectedCategoryIds.length;
    final bool allSelected = categoryCount == kAllCategories.length;
    final Map<String, String> names = <String, String>{
      for (final CategoryMeta c in kAllCategories) c.id: c.displayName,
    };
    final ButtonStyle quiet = TextButton.styleFrom(
      foregroundColor: f.muted,
      textStyle: AppText.strong15,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.x4,
        AppSpace.screen,
        AppSpace.x8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionHeader(
            'Who’s playing?',
            note: '${state.playerNames.length} of $kMaxPlayers',
          ),
          const SizedBox(height: AppSpace.x3),
          for (int i = 0; i < state.playerNames.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _PlayerRow(
                key: ValueKey('player_field_$i'),
                controller: _controllers[i],
                focusNode: _nameFocus[i],
                nextFocus:
                    i + 1 < state.playerNames.length ? _nameFocus[i + 1] : null,
                index: i,
                canRemove: canRemove,
                onChanged: (String value) =>
                    notifier.updatePlayerName(i, value),
                onRemove: () => notifier.removePlayer(i),
              ),
            ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              TextButton.icon(
                key: const Key('setup.addPlayer'),
                icon: const Icon(Icons.add, size: 22),
                label: const Text('Add player'),
                onPressed: state.playerNames.length < kMaxPlayers
                    ? () => notifier.addPlayer()
                    : null,
              ),
              TextButton(
                key: const Key('setup.validatePlayers'),
                style: quiet,
                onPressed: notifier.validatePlayers,
                child: const Text('Check names'),
              ),
              TextButton(
                key: const Key('setup.clearPlayers'),
                style: quiet,
                onPressed: notifier.clearPlayers,
                child: const Text('Clear'),
              ),
            ],
          ),
          if (state.validationError != null)
            _ErrorText(
              state.validationError!,
              key: const Key('setup.players.error'),
            ),
          const SizedBox(height: AppSpace.x8),
          SectionHeader('Pick the words', note: '$categoryCount picked'),
          const SizedBox(height: AppSpace.x3),
          Align(
            alignment: Alignment.centerLeft,
            child: PillChip(
              key: const Key('categories.all'),
              label: 'Everything',
              icon: Icons.done_all,
              selected: allSelected,
              onTap: () {
                FocusScope.of(context).unfocus();
                notifier.toggleAllCategories();
              },
            ),
          ),
          for (final (String title, List<(String, IconData)> group)
              in _kCategoryGroups) ...<Widget>[
            const SizedBox(height: AppSpace.x4),
            Text(title, style: AppText.strong15.copyWith(color: f.muted)),
            const SizedBox(height: AppSpace.x2),
            _ChipGrid(
              children: <Widget>[
                for (final (String id, IconData icon) in group)
                  PillChip(
                    key: Key('categories.card.$id'),
                    label: names[id] ?? id,
                    icon: icon,
                    fill: true,
                    selected: state.selectedCategoryIds.contains(id),
                    onTap: () {
                      FocusScope.of(context).unfocus();
                      notifier.toggleCategory(id);
                    },
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpace.x1),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('setup.validateCategories'),
              style: quiet,
              onPressed: notifier.validateCategories,
              child: const Text('Check categories'),
            ),
          ),
          if (state.categoryError != null)
            _ErrorText(
              state.categoryError!,
              key: const Key('categories.error'),
            ),
          const SizedBox(height: AppSpace.x8),
          const SectionHeader('Rules'),
          const SizedBox(height: AppSpace.x3),
          _buildRules(context, state, notifier),
          const SizedBox(height: AppSpace.x8),
          const SectionHeader('Your own words', note: 'Optional'),
          const SizedBox(height: AppSpace.x2),
          Text(
            'In-jokes, places, people you all know. They join the pool, or play '
            'on their own if you add at least $kMinCustomWords.',
            style: AppText.body15.copyWith(color: f.muted),
          ),
          const SizedBox(height: AppSpace.x3),
          TextField(
            key: const Key('options.customWords.input'),
            controller: _customWordsController,
            minLines: 3,
            maxLines: 5,
            style: AppText.body17,
            textCapitalization: TextCapitalization.none,
            // Keeps the Done button below the box above the keyboard.
            scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 190),
            decoration: const InputDecoration(
              hintText: 'apple, banana, cherry\nor one per line',
            ),
            onChanged: (String value) => notifier.setCustomWordsRaw(value),
          ),
          const SizedBox(height: AppSpace.x2),
          Row(
            children: <Widget>[
              // This box is last on the page and Enter adds a line, so there is
              // no other obvious way to close the keyboard.
              if (MediaQuery.viewInsetsOf(context).bottom > 0)
                TextButton(
                  key: const Key('options.customWords.done'),
                  onPressed: () => FocusScope.of(context).unfocus(),
                  child: const Text('Done'),
                ),
              Expanded(
                child: Text(
                  '${state.customWords.length} '
                  '${state.customWords.length == 1 ? 'word' : 'words'}'
                  '${state.customWords.length < kMinCustomWords && state.selectedCategoryIds.isEmpty ? ' (need $kMinCustomWords or more)' : ''}',
                  textAlign: TextAlign.right,
                  style: AppText.body15.copyWith(color: f.muted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRules(
    BuildContext context,
    SetupState state,
    SetupNotifier notifier,
  ) {
    final bool customActive =
        _customTimerSelected || !_kTimerPresets.contains(state.timerSeconds);

    return Panel(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.x1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _RuleRow(
            title: 'Imposters',
            subtitle: 'Up to ${state.maxImposterCount} with this group',
            below: Wrap(
              children: <Widget>[
                for (int i = 0; i < state.imposterCount; i++)
                  const Padding(
                    padding: EdgeInsets.only(right: 4, top: 4),
                    child: RingMark(size: 24),
                  ),
              ],
            ),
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
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 40),
                  child: Text(
                    '${state.imposterCount}',
                    key: const Key('options.imposterCount'),
                    textAlign: TextAlign.center,
                    style: AppText.display34,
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
          const _RuleDivider(),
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
          const _RuleDivider(),
          _RuleRow(
            title: 'Discussion timer',
            subtitle: state.timerEnabled
                ? 'You can keep talking at zero'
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
          if (state.timerEnabled)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpace.x4, 0, AppSpace.x4, AppSpace.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    key: const Key('options.timerDuration'),
                    spacing: AppSpace.x2,
                    runSpacing: AppSpace.x2,
                    children: <Widget>[
                      for (final preset in _kTimerPresets)
                        PillChip(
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
                      PillChip(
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
                    const SizedBox(height: AppSpace.x4),
                    TextField(
                      key: const Key('options.timerCustomInput'),
                      controller: _customTimerController,
                      keyboardType: TextInputType.number,
                      style: AppText.body17,
                      decoration: InputDecoration(
                        fillColor: AppField.home.ground,
                        labelText: 'Seconds',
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
      ),
    );
  }
}

const String _kTagline = 'One of you doesn’t know the word.\nFind them.';

/// Help and settings.
class _NavIcons extends StatelessWidget {
  const _NavIcons();

  @override
  Widget build(BuildContext context) {
    final Color color = AppField.of(context).on;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        IconButton(
          key: const Key('setup.howToPlayButton'),
          icon: Icon(Icons.help_outline, color: color, size: 26),
          tooltip: 'How to play',
          onPressed: () => context.push(AppRoutes.howToPlay),
        ),
        IconButton(
          key: const Key('setup.settingsButton'),
          icon: Icon(Icons.settings_outlined, color: color, size: 26),
          tooltip: 'Settings',
          onPressed: () => context.push(AppRoutes.settings),
        ),
      ],
    );
  }
}

/// Wordmark, tagline and the ten seats.
class _Hero extends StatelessWidget {
  const _Hero({required this.players});

  final int players;

  @override
  Widget build(BuildContext context) {
    return ResponsiveFrame(
      shrinkWrap: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpace.screen, AppSpace.x1, AppSpace.screen, AppSpace.x4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text('3 to 10 players, one phone',
                      style: AppText.strong15),
                ),
                const _NavIcons(),
              ],
            ),
            const SizedBox(height: AppSpace.x2),
            const FittedBox(
              fit: BoxFit.scaleDown,
              child: Wordmark(key: Key('setup.title')),
            ),
            const SizedBox(height: AppSpace.x3),
            Text(_kTagline, style: AppText.strong17),
            const SizedBox(height: AppSpace.x5),
            _Seats(players: players),
          ],
        ),
      ),
    );
  }
}

/// The left half of the window on desktop: the same poster, full height.
class _WidePoster extends StatelessWidget {
  const _WidePoster({required this.players});

  final int players;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) =>
          SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 40),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight - 80),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const FittedBox(
                fit: BoxFit.scaleDown,
                child: Wordmark(key: Key('setup.title'), size: 128),
              ),
              const SizedBox(height: AppSpace.x5),
              Text(_kTagline, style: AppText.strong17.copyWith(fontSize: 22)),
              const SizedBox(height: AppSpace.x10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: _Seats(players: players),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ten seats in two rows. A seat shows its token once a player takes it.
class _Seats extends StatelessWidget {
  const _Seats({required this.players});

  final int players;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          const double gap = 10;
          final double size = (box.maxWidth - gap * 4) / 5;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: <Widget>[
              for (int i = 0; i < kMaxPlayers; i++)
                AnimatedSwitcher(
                  duration: AppMotion.of(context, AppDurations.select),
                  transitionBuilder: (Widget child, Animation<double> a) =>
                      ScaleTransition(scale: a, child: child),
                  child: i < players
                      ? Token(key: ValueKey<int>(i), seat: i, size: size)
                      : EmptySeat(key: ValueKey<int>(-i - 1), size: size),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Two equal columns, or one when text is large. Keeps 25 categories short
/// enough to scan.
class _ChipGrid extends StatelessWidget {
  const _ChipGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final int columns = MediaQuery.textScalerOf(context).scale(10) > 14 ? 1 : 2;
    return Column(
      children: <Widget>[
        for (int start = 0; start < children.length; start += columns)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (int i = start; i < start + columns; i++) ...<Widget>[
                    if (i > start) const SizedBox(width: 6),
                    Expanded(
                      child: i < children.length
                          ? children[i]
                          : const SizedBox.shrink(),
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

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.nextFocus,
    required this.index,
    required this.canRemove,
    required this.onChanged,
    required this.onRemove,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  /// The next name field, or null on the last row, where the keyboard closes.
  final FocusNode? nextFocus;
  final int index;
  final bool canRemove;
  final ValueChanged<String> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppField f = AppField.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: f.panel, borderRadius: AppRadii.control),
      child: Row(
        children: <Widget>[
          const SizedBox(width: AppSpace.x2),
          Token(seat: index, size: 38),
          Expanded(
            child: Semantics(
              label: 'Player ${index + 1} name',
              child: TextField(
                key: Key('setup.playerNameField.$index'),
                controller: controller,
                focusNode: focusNode,
                style: AppText.strong17,
                textInputAction: nextFocus == null
                    ? TextInputAction.done
                    : TextInputAction.next,
                onEditingComplete: () {
                  final FocusNode? next = nextFocus;
                  next == null ? focusNode.unfocus() : next.requestFocus();
                },
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'Name ${index + 1}',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.x3,
                    vertical: AppSpace.x4,
                  ),
                ),
                onChanged: onChanged,
              ),
            ),
          ),
          IconButton(
            key: Key('setup.removePlayer.$index'),
            icon: const Icon(Icons.close, size: 22),
            onPressed: canRemove ? onRemove : null,
            tooltip: 'Remove player',
          ),
        ],
      ),
    );
  }
}

class _RuleDivider extends StatelessWidget {
  const _RuleDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(indent: AppSpace.x4, endIndent: AppSpace.x4);
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.below,
  });

  final String title;
  final String subtitle;
  final Widget trailing;

  /// Optional picture under the text.
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.x4,
        vertical: AppSpace.x3,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: AppText.strong17),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppText.body15
                      .copyWith(color: AppField.of(context).muted),
                ),
                if (below != null) ...<Widget>[
                  const SizedBox(height: AppSpace.x1),
                  below!,
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpace.x3),
          trailing,
        ],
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
    final AppField f = AppField.of(context);
    return IconButton(
      key: buttonKey,
      icon: Icon(icon, size: 24),
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: onPressed == null ? null : f.ground,
        shape: const CircleBorder(),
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
        style: AppText.strong15.copyWith(color: AppField.of(context).error),
      ),
    );
  }
}

/// Sticky bottom bar: what you are about to play, plus the Start button.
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
    return ActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (optionsError != null) ...<Widget>[
            Text(
              optionsError!,
              key: const Key('setup.optionsError'),
              textAlign: TextAlign.center,
              style: AppText.strong15.copyWith(color: AppField.home.error),
            ),
            const SizedBox(height: AppSpace.x2),
          ],
          Text(
            summary,
            textAlign: TextAlign.center,
            style: AppText.body15.copyWith(color: AppField.home.muted),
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
    );
  }
}

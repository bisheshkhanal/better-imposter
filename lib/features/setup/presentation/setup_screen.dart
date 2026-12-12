import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Timer duration presets shown in the dropdown.
const Set<int> _kTimerPresets = <int>{60, 120, 180, 300, 600};

/// Setup screen — the home screen of BetterImposter.
///
/// Players configure the game here: enter names, choose categories,
/// set options, and start the game. TASK-4 implements the player entry
/// section; TASK-5 and TASK-6 will add categories and options.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({
    super.key,
    this.enablePulseAnimation = true,
  });

  final bool enablePulseAnimation;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen>
    with SingleTickerProviderStateMixin {
  /// One [TextEditingController] per player field, kept in sync with
  /// provider state.
  final List<TextEditingController> _controllers = <TextEditingController>[];
  bool _isStarting = false;
  List<String>? _lastSyncedNames;
  late final AnimationController _pulseController;
  late final Animation<double> _scaleAnimation;
  bool _customTimerSelected = false;
  String? _customTimerError;
  late final TextEditingController _customTimerController;

  @override
  void initState() {
    super.initState();
    _customTimerController = TextEditingController();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    if (widget.enablePulseAnimation) {
      _pulseController.repeat(reverse: true);
    }
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _customTimerController.dispose();
    _pulseController.dispose();
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  /// Ensure we have one controller per player in state.
  void _syncControllers(List<String> playerNames) {
    // Step 1: match controller count by adding/removing from the end.
    while (_controllers.length < playerNames.length) {
      final index = _controllers.length;
      _controllers.add(
        TextEditingController(text: playerNames[index]),
      );
    }
    // Remove extras
    while (_controllers.length > playerNames.length) {
      _controllers.removeLast().dispose();
    }

    // Step 2: only sync controller content when the incoming names changed.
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(setupProvider);
    final notifier = ref.read(setupProvider.notifier);

    // Sync controller count with state
    _syncControllers(state.playerNames);

    final canRemove = state.playerNames.length > kMinPlayers;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'BetterImposter',
          key: const Key('setup.title'),
          style: theme.textTheme.titleLarge,
        ),
        actions: <Widget>[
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
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          children: <Widget>[
            // Section header
            const _SectionLabel(title: 'Players'),
            const SizedBox(height: 4),
            Text(
              'Add at least $kMinPlayers players to start',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 16),

            // Player name fields
            ...List<Widget>.generate(state.playerNames.length, (int index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: _PlayerTextField(
                        key: ValueKey('player_field_$index'),
                        controller: _controllers[index],
                        index: index,
                        onChanged: (String value) {
                          notifier.updatePlayerName(index, value);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      key: Key('setup.removePlayer.$index'),
                      icon: Icon(
                        Icons.close_sharp,
                        color: canRemove
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurface
                                .withValues(alpha: 0.25),
                      ),
                      onPressed:
                          canRemove ? () => notifier.removePlayer(index) : null,
                      tooltip: 'Remove player',
                    ),
                  ],
                ),
              );
            }),

            // Add player button
            Row(
              children: [
                TextButton.icon(
                  key: const Key('setup.addPlayer'),
                  icon: const Icon(Icons.person_add_outlined),
                  label: const Text('Add Player'),
                  onPressed: state.playerNames.length < kMaxPlayers
                      ? () => notifier.addPlayer()
                      : null,
                ),
                const Spacer(),
                TextButton(
                  key: const Key('setup.clearPlayers'),
                  onPressed: notifier.clearPlayers,
                  child: const Text('Clear Players'),
                ),
              ],
            ),

            // Validation error
            if (state.validationError != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                state.validationError!,
                key: const Key('setup.players.error'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Validate button (used by tests; in production this
            // will be part of "Start Game" flow in TASK-6)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                key: const Key('setup.validatePlayers'),
                onPressed: () {
                  notifier.validatePlayers();
                },
                child: const Text('Validate Players'),
              ),
            ),

            const SizedBox(height: 32),

            // ── Category selection section ────────────────────
            const _SectionLabel(title: 'Categories'),
            const SizedBox(height: 4),
            Text(
              'Pick the word categories for this game',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 16),

            // "All Categories" toggle
            _CategoryChip(
              key: const Key('categories.all'),
              label: 'All Categories',
              emoji: '🌟',
              selected:
                  state.selectedCategoryIds.length == kAllCategories.length,
              onTap: () => notifier.toggleAllCategories(),
            ),
            const SizedBox(height: 12),

            // Category grid
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final cat in kAllCategories)
                  _CategoryChip(
                    key: Key('categories.card.${cat.id}'),
                    label: cat.displayName,
                    emoji: cat.emoji,
                    selected: state.selectedCategoryIds.contains(cat.id),
                    onTap: () => notifier.toggleCategory(cat.id),
                  ),
              ],
            ),

            // Category validation error
            if (state.categoryError != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                state.categoryError!,
                key: const Key('categories.error'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Validate categories button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                key: const Key('setup.validateCategories'),
                onPressed: () {
                  notifier.validateCategories();
                },
                child: const Text('Validate Categories'),
              ),
            ),

            const SizedBox(height: 32),

            // ── Game options section ─────────────────────────────────
            const _SectionLabel(title: 'Game Options'),
            const SizedBox(height: 16),

            // Imposter count
            _OptionRow(
              label: 'Number of Imposters',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton(
                    key: const Key('options.imposterCount.decrement'),
                    icon: const Icon(Icons.remove_circle_outline),
                    tooltip: 'Fewer imposters',
                    onPressed: state.imposterCount > 1
                        ? () =>
                            notifier.setImposterCount(state.imposterCount - 1)
                        : null,
                  ),
                  Container(
                    key: const Key('options.imposterCount'),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      '${state.imposterCount}',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    key: const Key('options.imposterCount.increment'),
                    icon: const Icon(Icons.add_circle_outline),
                    tooltip: 'More imposters',
                    onPressed: state.imposterCount < state.maxImposterCount
                        ? () =>
                            notifier.setImposterCount(state.imposterCount + 1)
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Hints toggle
            _OptionRow(
              label: 'Show Hints to Imposter',
              child: Switch(
                key: const Key('options.hintsToggle'),
                value: state.hintEnabled,
                onChanged: (bool value) => notifier.setHintEnabled(value),
              ),
            ),
            const SizedBox(height: 12),

            // Timer toggle
            _OptionRow(
              label: 'Discussion Timer',
              child: Switch(
                key: const Key('options.timerToggle'),
                value: state.timerEnabled,
                onChanged: (bool value) => notifier.setTimerEnabled(value),
              ),
            ),

            // Timer duration (only visible when timer enabled)
            if (state.timerEnabled) ...<Widget>[
              const SizedBox(height: 12),
              _OptionRow(
                label: 'Timer Duration',
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outline),
                    borderRadius: BorderRadius.circular(8),
                    color: theme.colorScheme.surface,
                  ),
                  child: DropdownButton<int>(
                    key: const Key('options.timerDuration'),
                    value: (_customTimerSelected ||
                            !_kTimerPresets.contains(state.timerSeconds))
                        ? -1
                        : state.timerSeconds,
                    items: const <DropdownMenuItem<int>>[
                      DropdownMenuItem(value: 60, child: Text('1 min')),
                      DropdownMenuItem(value: 120, child: Text('2 min')),
                      DropdownMenuItem(value: 180, child: Text('3 min')),
                      DropdownMenuItem(value: 300, child: Text('5 min')),
                      DropdownMenuItem(value: 600, child: Text('10 min')),
                      DropdownMenuItem(value: -1, child: Text('Custom...')),
                    ],
                    onChanged: (int? value) {
                      if (value == null) return;
                      if (value == -1) {
                        setState(() {
                          _customTimerSelected = true;
                          _customTimerController.text =
                              state.timerSeconds.toString();
                        });
                      } else {
                        setState(() {
                          _customTimerSelected = false;
                          _customTimerError = null;
                        });
                        notifier.setTimerSeconds(value);
                      }
                    },
                    dropdownColor: theme.colorScheme.surface,
                    style: theme.textTheme.bodyLarge,
                    underline: const SizedBox.shrink(),
                  ),
                ),
              ),
              if (_customTimerSelected)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      TextField(
                        key: const Key('options.timerCustomInput'),
                        controller: _customTimerController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Custom timer (seconds)',
                          border: const OutlineInputBorder(),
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
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            _customTimerError!,
                            key: const Key('options.timerCustomError'),
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error),
                          ),
                        ),
                    ],
                  ),
                ),
            ],

            const SizedBox(height: 24),

            // ── Custom words section ────────────────────────────────
            Text(
              'Custom Words (Optional)',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Add your own words to the pool. Need at least 5 if not using categories.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('options.customWords.input'),
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'apple, banana, cherry...\nor one per line',
                border: const OutlineInputBorder(),
                contentPadding: const EdgeInsets.all(12),
                helperText:
                    '${state.customWords.length} words entered${state.customWords.length < 5 && state.selectedCategoryIds.isEmpty ? ' (need 5+)' : ''}',
              ),
              onChanged: (String value) => notifier.setCustomWordsRaw(value),
            ),

            const SizedBox(height: 32),

            // ── Start Game button ────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: ElevatedButton(
                  key: const Key('setup.startGame'),
                  onPressed: (_isStarting || !notifier.hasValidPlayers())
                      ? null
                      : () async {
                          notifier.validateAndSetOptionsError();
                          if (!notifier.canStartGame()) return;
                          final config = notifier.buildGameConfig();
                          setState(() => _isStarting = true);
                          try {
                            await ref
                                .read(gameProvider.notifier)
                                .startGame(config);
                            if (context.mounted) {
                              context.go(AppRoutes.reveal);
                            }
                          } catch (error) {
                            if (context.mounted) {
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
                        },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                  child: const Text('Start Game'),
                ),
              ),
            ),

            if (state.optionsError != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  state.optionsError!,
                  key: const Key('setup.optionsError'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlayerTextField extends StatefulWidget {
  const _PlayerTextField({
    super.key,
    required this.controller,
    required this.index,
    required this.onChanged,
  });

  final TextEditingController controller;
  final int index;
  final ValueChanged<String> onChanged;

  @override
  State<_PlayerTextField> createState() => _PlayerTextFieldState();
}

class _PlayerTextFieldState extends State<_PlayerTextField> {
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: Key('setup.playerNameField.${widget.index}'),
      controller: widget.controller,
      focusNode: _focusNode,
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: 'Player ${widget.index + 1}',
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      textInputAction: TextInputAction.next,
      onChanged: widget.onChanged,
    );
  }
}

/// A tappable chip used for category selection.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    super.key,
    required this.label,
    required this.emoji,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? scheme.primary : scheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outline,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(emoji, style: theme.textTheme.titleLarge),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? scheme.onPrimary : scheme.onSurface,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (selected) ...<Widget>[
              const SizedBox(width: 4),
              Icon(Icons.check, size: 16, color: scheme.onPrimary),
            ],
          ],
        ),
      ),
    );
  }
}

/// A row with a label and a trailing widget for game options.
class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyLarge,
          ),
        ),
        child,
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.primary,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Divider(
          color: theme.colorScheme.outline,
          thickness: 1,
          height: 1,
        ),
      ],
    );
  }
}

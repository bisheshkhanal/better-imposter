import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/field_scaffold.dart';
import 'package:better_imposter/core/widgets/primary_button.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Shows a confirmation dialog when the user attempts to quit a game.
///
/// Returns `true` if the user chose to quit, `false` or `null` otherwise.
Future<bool?> showConfirmQuitDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => FieldTheme(
      field: AppField.sheet,
      child: AlertDialog(
        scrollable: true,
        title: const Text('LEAVE THIS GAME?'),
        content: const Text(
          'This round and all scores will be lost. Your players and settings stay.',
        ),
        actions: <Widget>[
          PrimaryButton(
            buttonKey: const Key('confirmQuit.cancel'),
            label: 'Keep playing',
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          const SizedBox(height: AppSpace.x2),
          SecondaryButton(
            buttonKey: const Key('confirmQuit.quit'),
            label: 'Leave',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    ),
  );
}

/// Asks for confirmation, then ends the session and returns to setup.
Future<void> confirmAndQuit(BuildContext context, WidgetRef ref) async {
  final bool? shouldQuit = await showConfirmQuitDialog(context);
  if (shouldQuit == true && context.mounted) {
    ref.read(gameProvider.notifier).restartFull();
    ref.read(setupProvider.notifier).resetForNewGame();
    GoRouter.of(context).go(AppRoutes.setup);
  }
}

/// Visible way out of a round. iPhones have no system back button and the
/// gameplay routes have no page beneath them to swipe back to.
class QuitButton extends ConsumerWidget {
  const QuitButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      key: const Key('game.quit'),
      tooltip: 'Quit game',
      icon: const Icon(Icons.close),
      onPressed: () => confirmAndQuit(context, ref),
    );
  }
}

/// Wraps a child widget with back-navigation interception.
///
/// When the user attempts to navigate back (system back button, swipe, etc.),
/// a confirmation dialog is shown. If confirmed, navigates to the setup screen.
///
/// Use this on all game screens (reveal, discussion, round-end) to prevent
/// accidental exits during gameplay.
class ConfirmQuitScope extends ConsumerWidget {
  /// The child widget to wrap.
  final Widget child;

  const ConfirmQuitScope({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) confirmAndQuit(context, ref);
      },
      child: child,
    );
  }
}

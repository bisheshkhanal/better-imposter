import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/features/game/providers/game_provider.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';

/// Shows a confirmation dialog when the user attempts to quit a game.
///
/// Returns `true` if the user chose to quit, `false` or `null` otherwise.
Future<bool?> showConfirmQuitDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      backgroundColor: Theme.of(dialogContext).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Text(
        'Quit Game?',
        style: Theme.of(dialogContext).textTheme.headlineSmall,
      ),
      content: Text(
        'Your current game progress will be lost.',
        style: Theme.of(dialogContext).textTheme.bodyMedium,
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('confirmQuit.cancel'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const Key('confirmQuit.quit'),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(dialogContext).colorScheme.error,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Quit'),
        ),
      ],
    ),
  );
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
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) return;
        final bool? shouldQuit = await showConfirmQuitDialog(context);
        if (shouldQuit == true && context.mounted) {
          ref.read(gameProvider.notifier).restartFull();
          ref.read(setupProvider.notifier).resetForNewGame();
          GoRouter.of(context).go(AppRoutes.setup);
        }
      },
      child: child,
    );
  }
}

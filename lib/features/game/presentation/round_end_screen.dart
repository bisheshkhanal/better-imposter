import 'package:flutter/material.dart';

import 'package:better_imposter/core/widgets/confirm_quit_scope.dart';

/// Round end screen — shows results after a round concludes.
///
/// Wrapped in [ConfirmQuitScope] so the user must confirm before
/// navigating away. This is a placeholder scaffold; game-end logic
/// will be added in later tasks.
class RoundEndScreen extends StatelessWidget {
  const RoundEndScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ConfirmQuitScope(
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.5,
              colors: [
                Theme.of(context).colorScheme.surface,
                Theme.of(context).scaffoldBackgroundColor,
              ],
            ),
          ),
          child: Center(
            child: Text(
              'Round End',
              key: const Key('roundEnd.title'),
              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

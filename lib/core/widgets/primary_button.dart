import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// Full-width call to action.
///
/// Disabled when [onPressed] is null. Set [busy] to show a spinner and
/// ignore taps. Long labels wrap; they are never cut off.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.buttonKey,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  /// Key applied to the inner [ElevatedButton], so tests can read its
  /// `onPressed` state. [key] stays on the wrapper.
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        key: buttonKey,
        onPressed: busy ? null : onPressed,
        child: busy
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AppField.of(context).on,
                  semanticsLabel: 'Starting',
                ),
              )
            : Text(label.toUpperCase(), textAlign: TextAlign.center),
      ),
    );
  }
}

/// Full-width outlined button for the second action on a screen.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.buttonKey,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Key applied to the inner [OutlinedButton].
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        key: buttonKey,
        onPressed: onPressed,
        child: Text(label.toUpperCase(), textAlign: TextAlign.center),
      ),
    );
  }
}

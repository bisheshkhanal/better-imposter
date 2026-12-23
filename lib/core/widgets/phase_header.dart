import 'package:flutter/material.dart';

import 'package:better_imposter/core/theme/app_theme.dart';

/// Top row of every gameplay screen: where we are, then the actions.
class PhaseHeader extends StatelessWidget {
  const PhaseHeader(this.title, {super.key, this.actions = const <Widget>[]});

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpace.tap),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(title, style: AppText.strong17)),
          ...actions,
        ],
      ),
    );
  }
}

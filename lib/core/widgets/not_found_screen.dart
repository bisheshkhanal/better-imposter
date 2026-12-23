import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/art/rings.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/action_bar.dart';
import 'package:better_imposter/core/widgets/field_scaffold.dart';
import 'package:better_imposter/core/widgets/primary_button.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';

/// Fallback for unknown routes.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FieldScaffold(
      field: AppField.alarm,
      backdrop: const RingBackdrop(center: Alignment(0, -0.35), slip: kSlip),
      child: Column(
        children: <Widget>[
          Expanded(
            child: SafeArea(
              bottom: false,
              child: ResponsiveFrame(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpace.screen),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const Center(child: RingMark(size: 168)),
                        const SizedBox(height: AppSpace.x8),
                        Text(
                          'THIS PAGE IS AN IMPOSTER',
                          key: const Key('notFound.title'),
                          textAlign: TextAlign.center,
                          style: AppText.display34,
                        ),
                        const SizedBox(height: AppSpace.x3),
                        Text(
                          'There is nothing at this address.',
                          textAlign: TextAlign.center,
                          style: AppText.body17,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          ActionBar(
            child: PrimaryButton(
              buttonKey: const Key('notFound.goHome'),
              label: 'Back to the game',
              onPressed: () => context.go(AppRoutes.setup),
            ),
          ),
        ],
      ),
    );
  }
}

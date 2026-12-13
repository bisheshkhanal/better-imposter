import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/mono_counter.dart';
import 'package:better_imposter/core/widgets/paper_card.dart';
import 'package:better_imposter/core/widgets/primary_button.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';

/// Branded fallback screen for unknown routes.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ResponsiveFrame(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.screen),
              child: PaperCard(
                rotation: -1.25,
                tab: 'Missing record',
                padding: const EdgeInsets.all(AppSpace.x6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const MonoCounter('Error 404', color: AppColors.signal),
                    const SizedBox(height: AppSpace.x5),
                    Text(
                      'CASE NOT FOUND',
                      key: const Key('notFound.title'),
                      style: AppText.display40.copyWith(
                        color: AppColors.paperInk,
                      ),
                    ),
                    const SizedBox(height: AppSpace.x4),
                    const Divider(color: AppColors.paperLine, thickness: 2),
                    const SizedBox(height: AppSpace.x4),
                    Text(
                      'That route is not in the file. Return to briefing and open a new case.',
                      style: AppText.body16.copyWith(color: AppColors.paperInk),
                    ),
                    const SizedBox(height: AppSpace.x6),
                    PrimaryButton(
                      buttonKey: const Key('notFound.goHome'),
                      label: 'Back to briefing',
                      onPressed: () => context.go(AppRoutes.setup),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

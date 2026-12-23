import 'package:flutter/material.dart';

import 'package:better_imposter/core/router/app_router.dart';
import 'package:better_imposter/core/theme/app_theme.dart';

class BetterImposterApp extends StatelessWidget {
  const BetterImposterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Better Imposter',
      routerConfig: appRouter,
      theme: AppTheme.offCentre,
      debugShowCheckedModeBanner: false,
    );
  }
}

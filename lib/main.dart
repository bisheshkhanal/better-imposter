import 'package:better_imposter/app.dart';
import 'package:better_imposter/features/setup/data/setup_storage.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SharedPreferences preferences = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: <Override>[
        setupStorageProvider.overrideWithValue(
          SharedPreferencesSetupStorage(preferences),
        ),
      ],
      child: const BetterImposterApp(),
    ),
  );
}

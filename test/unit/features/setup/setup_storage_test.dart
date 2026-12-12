import 'package:better_imposter/features/setup/data/setup_storage.dart';
import 'package:better_imposter/features/setup/providers/setup_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemorySetupStorage implements SetupStorage {
  SavedSetup? saved;
  int clearCalls = 0;

  @override
  Future<void> clear() async {
    clearCalls++;
    saved = null;
  }

  @override
  SavedSetup? load() => saved;

  @override
  Future<void> save(SavedSetup setup) async {
    saved = setup;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SharedPreferences storage round-trips a saved setup', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final storage = SharedPreferencesSetupStorage(preferences);
    const setup = SavedSetup(
      playerNames: <String>['Alice', 'Bob', 'Charlie'],
      selectedCategoryIds: <String>{'animals', 'sports'},
      imposterCount: 2,
      hintEnabled: false,
      timerEnabled: true,
      timerSeconds: 300,
      customWordsRaw: 'Apple, Banana',
    );

    await storage.save(setup);
    final SavedSetup? loaded = storage.load();

    expect(loaded?.playerNames, setup.playerNames);
    expect(loaded?.selectedCategoryIds, setup.selectedCategoryIds);
    expect(loaded?.imposterCount, 2);
    expect(loaded?.hintEnabled, isFalse);
    expect(loaded?.timerEnabled, isTrue);
    expect(loaded?.timerSeconds, 300);
    expect(loaded?.customWordsRaw, 'Apple, Banana');
  });

  test('corrupted preferences load safely as no saved setup', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      SharedPreferencesSetupStorage.key: '{not json',
    });
    final SharedPreferences preferences = await SharedPreferences.getInstance();

    expect(SharedPreferencesSetupStorage(preferences).load(), isNull);
  });

  test('saved values are clamped and unknown categories are ignored', () {
    final saved = SavedSetup.fromJson(<String, dynamic>{
      'playerNames': List<String>.generate(12, (int i) => 'P$i'),
      'selectedCategoryIds': <String>['animals', 'unknown_category'],
      'imposterCount': 50,
      'timerSeconds': -10,
      'hintEnabled': 'invalid',
      'timerEnabled': 1,
      'customWordsRaw': 42,
    });

    expect(saved.playerNames, hasLength(kMaxPlayers));
    expect(saved.selectedCategoryIds, <String>{'animals'});
    expect(saved.imposterCount, kMaxPlayers - 1);
    expect(saved.timerSeconds, kMinTimerSeconds);
    expect(saved.hintEnabled, isTrue);
    expect(saved.timerEnabled, isFalse);
    expect(saved.customWordsRaw, isEmpty);
  });

  test('notifier initializes from storage and saves every setup mutation',
      () async {
    final storage = _MemorySetupStorage()
      ..saved = const SavedSetup(
        playerNames: <String>['Alice', 'Bob', 'Charlie'],
        selectedCategoryIds: <String>{'animals'},
        imposterCount: 1,
        hintEnabled: true,
        timerEnabled: false,
        timerSeconds: 120,
        customWordsRaw: '',
      );
    final notifier = SetupNotifier(storage: storage);

    expect(notifier.state.playerNames, <String>['Alice', 'Bob', 'Charlie']);
    notifier.setHintEnabled(false);
    await Future<void>.delayed(Duration.zero);

    expect(storage.saved?.hintEnabled, isFalse);
  });

  test('party resets retain setup and clearPlayers wipes it', () async {
    final storage = _MemorySetupStorage();
    final notifier = SetupNotifier(storage: storage);
    notifier.updatePlayerName(0, 'Alice');
    notifier.updatePlayerName(1, 'Bob');
    notifier.updatePlayerName(2, 'Charlie');
    notifier.toggleCategory('animals');

    notifier.resetForNewGame();
    expect(notifier.state.playerNames, <String>['Alice', 'Bob', 'Charlie']);
    expect(notifier.state.selectedCategoryIds, <String>{'animals'});

    notifier.resetForSamePlayers(<String>['Alice', 'Bob', 'Charlie']);
    expect(notifier.state.selectedCategoryIds, <String>{'animals'});

    notifier.clearPlayers();
    await Future<void>.delayed(Duration.zero);
    expect(notifier.state.playerNames, <String>['', '', '']);
    expect(storage.clearCalls, 1);
    expect(storage.saved, isNull);
  });
}

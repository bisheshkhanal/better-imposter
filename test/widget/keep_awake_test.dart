import 'package:better_imposter/core/widgets/keep_awake.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const String _channel =
    'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle';

void main() {
  testWidgets('stays on across overlapping screens, off after the last',
      (WidgetTester tester) async {
    int toggles = 0;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMessageHandler(_channel, (ByteData? _) async {
      toggles++;
      return const StandardMessageCodec().encodeMessage(<Object?>[null]);
    });
    addTearDown(() => messenger.setMockMessageHandler(_channel, null));

    Widget screens(List<String> names) => Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: <Widget>[
              for (final String name in names)
                KeepAwake(key: ValueKey<String>(name), child: Text(name)),
            ],
          ),
        );

    await tester.pumpWidget(screens(<String>['reveal']));
    expect(toggles, 1, reason: 'on');
    await tester.pumpWidget(screens(<String>['reveal', 'discussion']));
    await tester.pumpWidget(screens(<String>['discussion']));
    expect(toggles, 1, reason: 'still on through the transition');
    await tester.pumpWidget(screens(<String>[]));
    expect(toggles, 2, reason: 'off');
  });
}

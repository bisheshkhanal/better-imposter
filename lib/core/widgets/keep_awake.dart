import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while at least one [KeepAwake] is mounted.
///
/// The count matters during page transitions: the incoming screen mounts
/// before the outgoing one is disposed, so a plain enable/disable pair would
/// leave the wakelock off on the new screen.
class KeepAwake extends StatefulWidget {
  const KeepAwake({super.key, required this.child});

  final Widget child;

  @override
  State<KeepAwake> createState() => _KeepAwakeState();
}

class _KeepAwakeState extends State<KeepAwake> {
  static int _mounted = 0;

  @override
  void initState() {
    super.initState();
    _mounted++;
    if (_mounted == 1) unawaited(_set(true));
  }

  @override
  void dispose() {
    _mounted--;
    if (_mounted == 0) unawaited(_set(false));
    super.dispose();
  }

  /// The wakelock is optional, so an unsupported platform is not an error.
  static Future<void> _set(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

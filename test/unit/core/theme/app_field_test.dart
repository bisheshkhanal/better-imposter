import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  return la > lb ? (la + 0.05) / (lb + 0.05) : (lb + 0.05) / (la + 0.05);
}

void main() {
  const Map<String, AppField> fields = <String, AppField>{
    'home': AppField.home,
    'hidden': AppField.hidden,
    'talk': AppField.talk,
    'alarm': AppField.alarm,
    'won': AppField.won,
    'sheet': AppField.sheet,
  };

  fields.forEach((String name, AppField f) {
    test('$name: text is at least 4.5:1 on every surface it may sit on', () {
      for (final Color surface in <Color>[f.ground, f.tone, f.panel]) {
        for (final Color text in <Color>[f.on, f.muted, f.error]) {
          expect(_contrast(text, surface), greaterThanOrEqualTo(4.5),
              reason: '$text on $surface');
        }
      }
      expect(_contrast(f.onAction, f.action), greaterThanOrEqualTo(4.5));
    });

    test('$name: controls are at least 3:1 against the ground', () {
      expect(_contrast(f.line, f.ground), greaterThanOrEqualTo(3));
      expect(_contrast(f.action, f.ground), greaterThanOrEqualTo(3));
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/common/enums/mood.dart';
import 'package:take_your_meds/common/theme/mood_theme.dart';

double _contrastRatio(Color a, Color b) {
  final double aLuminance = a.computeLuminance();
  final double bLuminance = b.computeLuminance();
  final double lighter = aLuminance > bLuminance ? aLuminance : bLuminance;
  final double darker = aLuminance > bLuminance ? bLuminance : aLuminance;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('mood palettes keep readable text contrast in both themes', () {
    for (final MoodPalette palette in <MoodPalette>[
      MoodPalette.light,
      MoodPalette.dark,
    ]) {
      for (final Mood mood in <Mood>[
        Mood.good,
        Mood.meh,
        Mood.bad,
      ]) {
        final double ratio = _contrastRatio(
          palette.backgroundFor(mood),
          palette.foregroundFor(mood),
        );
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '$mood contrast ratio is $ratio',
        );
      }
    }
  });

  test('mood icons are distinct', () {
    final Set<IconData> icons = {
      Mood.good.icon,
      Mood.meh.icon,
      Mood.bad.icon,
    };
    expect(icons.length, 3);
  });
}

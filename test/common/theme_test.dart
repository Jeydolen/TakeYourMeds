import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/common/theme/dark_theme.dart';
import 'package:take_your_meds/common/theme/mood_theme.dart';
import 'package:take_your_meds/common/theme/theme.dart';

double _contrastRatio(Color a, Color b) {
  final double aLuminance = a.computeLuminance();
  final double bLuminance = b.computeLuminance();
  final double lighter = aLuminance > bLuminance ? aLuminance : bLuminance;
  final double darker = aLuminance > bLuminance ? bLuminance : aLuminance;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('light and dark themes are built from the blue seed', () {
    expect(lightColorScheme.brightness, Brightness.light);
    expect(darkColorScheme.brightness, Brightness.dark);
    expect(theme.colorScheme, lightColorScheme);
    expect(darkTheme.colorScheme, darkColorScheme);
    expect(theme.useMaterial3, isTrue);
    expect(darkTheme.useMaterial3, isTrue);
  });

  test('light and dark themes expose the matching mood palette', () {
    expect(theme.extension<MoodPalette>(), same(MoodPalette.light));
    expect(darkTheme.extension<MoodPalette>(), same(MoodPalette.dark));
  });

  test('core colour roles keep readable contrast in both themes', () {
    for (final ThemeData appTheme in <ThemeData>[theme, darkTheme]) {
      final ColorScheme scheme = appTheme.colorScheme;
      final List<(String, Color, Color)> pairs = <(String, Color, Color)>[
        ('primary', scheme.primary, scheme.onPrimary),
        ('secondary', scheme.secondary, scheme.onSecondary),
        ('tertiary', scheme.tertiary, scheme.onTertiary),
        ('error', scheme.error, scheme.onError),
        ('surface', scheme.surface, scheme.onSurface),
        ('surfaceVariant', scheme.surface, scheme.onSurfaceVariant),
        (
          'secondaryContainer',
          scheme.secondaryContainer,
          scheme.onSecondaryContainer,
        ),
        ('inverseSurface', scheme.inverseSurface, scheme.onInverseSurface),
      ];

      for (final (String name, Color background, Color foreground) in pairs) {
        final double ratio = _contrastRatio(background, foreground);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '${scheme.brightness.name} $name contrast ratio is $ratio',
        );
      }
    }
  });
}

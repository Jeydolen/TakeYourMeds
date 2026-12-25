import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/common/enums/mood.dart';

/// Theme-aware colours and icons for the mood tracker.
///
/// Mood colours are semantic (green / orange / red) and intentionally not
/// derived from the Material You wallpaper palette. Tonal container pairs keep
/// readable contrast in both light and dark themes.
class MoodPalette extends ThemeExtension<MoodPalette> {
  const MoodPalette({
    required this.goodBackground,
    required this.goodForeground,
    required this.mehBackground,
    required this.mehForeground,
    required this.badBackground,
    required this.badForeground,
  });

  static const MoodPalette light = MoodPalette(
    goodBackground: Color(0xFFC8F0D2),
    goodForeground: Color(0xFF0B4F24),
    mehBackground: Color(0xFFFFE0B2),
    mehForeground: Color(0xFF6A3B00),
    badBackground: Color(0xFFFFDAD6),
    badForeground: Color(0xFF7C1D1D),
  );

  static const MoodPalette dark = MoodPalette(
    goodBackground: Color(0xFF1E4D2B),
    goodForeground: Color(0xFFB8F5C4),
    mehBackground: Color(0xFF5B3A00),
    mehForeground: Color(0xFFFFDDB8),
    badBackground: Color(0xFF5F1A1A),
    badForeground: Color(0xFFFFDAD6),
  );

  final Color goodBackground;
  final Color goodForeground;
  final Color mehBackground;
  final Color mehForeground;
  final Color badBackground;
  final Color badForeground;

  static MoodPalette of(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return theme.extension<MoodPalette>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  Color backgroundFor(Mood mood) {
    return switch (mood) {
      Mood.good => goodBackground,
      Mood.meh || Mood.none => mehBackground,
      Mood.bad => badBackground,
    };
  }

  Color foregroundFor(Mood mood) {
    return switch (mood) {
      Mood.good => goodForeground,
      Mood.meh || Mood.none => mehForeground,
      Mood.bad => badForeground,
    };
  }

  @override
  MoodPalette copyWith({
    Color? goodBackground,
    Color? goodForeground,
    Color? mehBackground,
    Color? mehForeground,
    Color? badBackground,
    Color? badForeground,
  }) {
    return MoodPalette(
      goodBackground: goodBackground ?? this.goodBackground,
      goodForeground: goodForeground ?? this.goodForeground,
      mehBackground: mehBackground ?? this.mehBackground,
      mehForeground: mehForeground ?? this.mehForeground,
      badBackground: badBackground ?? this.badBackground,
      badForeground: badForeground ?? this.badForeground,
    );
  }

  @override
  MoodPalette lerp(ThemeExtension<MoodPalette>? other, double t) {
    if (other is! MoodPalette) {
      return this;
    }

    return MoodPalette(
      goodBackground: Color.lerp(goodBackground, other.goodBackground, t)!,
      goodForeground: Color.lerp(goodForeground, other.goodForeground, t)!,
      mehBackground: Color.lerp(mehBackground, other.mehBackground, t)!,
      mehForeground: Color.lerp(mehForeground, other.mehForeground, t)!,
      badBackground: Color.lerp(badBackground, other.badBackground, t)!,
      badForeground: Color.lerp(badForeground, other.badForeground, t)!,
    );
  }
}

extension MoodPresentation on Mood {
  IconData get icon {
    return switch (this) {
      Mood.good => Icons.sentiment_very_satisfied_rounded,
      Mood.meh => Icons.sentiment_neutral_rounded,
      Mood.bad => Icons.sentiment_dissatisfied_rounded,
      Mood.none => Icons.sentiment_neutral_outlined,
    };
  }
}

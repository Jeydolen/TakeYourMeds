import 'package:flutter_test/flutter_test.dart';
import 'package:take_your_meds/common/enums/day.dart';

void main() {
  group('Day.fromString', () {
    test('returns the matching day for every valid key', () {
      for (final day in Day.values) {
        expect(Day.fromString(day.string), day);
      }
    });

    test('unknown input returns null instead of throwing', () {
      // Regression: firstWhere throws a StateError (an Error, not an
      // Exception) on unknown keys; fromString used to crash here.
      expect(Day.fromString('monday'), isNull);
      expect(Day.fromString('lundi'), isNull);
      expect(Day.fromString(''), isNull);
    });

    test('does not throw on garbage input', () {
      expect(() => Day.fromString('%&/'), returnsNormally);
    });
  });

  group('Day.weekDay', () {
    test('matches DateTime weekday numbering (1 = monday, 7 = sunday)', () {
      expect(Day.monday.weekDay, 1);
      expect(Day.sunday.weekDay, 7);
    });
  });
}

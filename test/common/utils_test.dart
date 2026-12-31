import 'package:flutter_test/flutter_test.dart';
import 'package:take_your_meds/common/utils.dart';

void main() {
  group('StringExtension.capitalize', () {
    test('uppercases first character and lowercases the rest', () {
      expect("hEllo WorLD".capitalize(), "Hello world");
      expect("peter".capitalize(), "Peter");
    });
  });

  group('isSameDay', () {
    final a = DateTime(2026, 3, 15, 8, 30);
    final b = DateTime(2026, 3, 15, 21, 45);
    final c = DateTime(2026, 3, 16);

    test('same calendar day returns true', () {
      expect(isSameDay(a, b), isTrue);
    });

    test('different day returns false', () {
      expect(isSameDay(a, c), isFalse);
    });
  });

  group('isSameMonth', () {
    final january = DateTime(2026, 1, 5);
    final lateJanuary = DateTime(2026, 1, 31, 23, 59);
    final february = DateTime(2026, 2, 1);

    test('same month returns true', () {
      expect(isSameMonth(january, lateJanuary), isTrue);
    });

    test('different month returns false', () {
      expect(isSameMonth(january, february), isFalse);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/medication.dart';

void main() {
  group('formatDose', () {
    test('formats whole numbers without a decimal part', () {
      expect(formatDose(0), '0');
      expect(formatDose(2), '2');
      expect(formatDose(2.0), '2');
      expect(formatDose(500), '500');
    });

    test('keeps meaningful decimal digits', () {
      expect(formatDose(2.5), '2.5');
      expect(formatDose(0.125), '0.125');
      expect(formatDose(12.50), '12.5');
    });

    test('removes floating-point noise from computed totals', () {
      expect(formatDose(0.1 * 3), '0.3');
      expect(formatDose(0.1 + 0.2), '0.3');
      expect(formatDose(0.7 * 3), '2.1');
    });

    test('handles non-finite values without throwing', () {
      expect(formatDose(double.infinity), 'Infinity');
      expect(formatDose(double.negativeInfinity), '-Infinity');
      expect(formatDose(double.nan), 'NaN');
    });
  });

  group('Medication.parseDose', () {
    test('accepts integers and decimal values with a dot or a comma', () {
      expect(Medication.parseDose('2'), 2.0);
      expect(Medication.parseDose('2.5'), 2.5);
      expect(Medication.parseDose('2,5'), 2.5);
      expect(Medication.parseDose('0'), 0.0);
      expect(Medication.parseDose('0.125'), 0.125);
    });

    test('trims surrounding whitespace', () {
      expect(Medication.parseDose('  2,5  '), 2.5);
    });

    test('accepts leading or trailing separators as valid numbers', () {
      expect(Medication.parseDose('.5'), 0.5);
      expect(Medication.parseDose(',5'), 0.5);
      expect(Medication.parseDose('2.'), 2.0);
      expect(Medication.parseDose('2,'), 2.0);
    });

    test('rejects missing, empty, and malformed input', () {
      expect(Medication.parseDose(null), isNull);
      expect(Medication.parseDose(''), isNull);
      expect(Medication.parseDose('   '), isNull);
      expect(Medication.parseDose('.'), isNull);
      expect(Medication.parseDose(','), isNull);
      expect(Medication.parseDose('abc'), isNull);
      expect(Medication.parseDose('1,2,3'), isNull);
      expect(Medication.parseDose('1.2.3'), isNull);
    });

    test('rejects negative and non-finite values', () {
      expect(Medication.parseDose('-1'), isNull);
      expect(Medication.parseDose('-0.5'), isNull);
      expect(Medication.parseDose('Infinity'), isNull);
      expect(Medication.parseDose('NaN'), isNull);
      expect(Medication.parseDose('1e999'), isNull);
    });
  });

  group('Medication decimal support', () {
    test('formattedDose and toString omit trailing .0', () {
      final Medication whole = Medication(
        'Aspirine',
        2.0,
        Unit.mg,
        '/',
        'uid-1',
      );
      final Medication decimal = Medication(
        'Aspirine',
        2.5,
        Unit.mg,
        '/',
        'uid-2',
      );

      expect(whole.formattedDose, '2');
      expect(whole.toString(), 'Aspirine 2 mg');
      expect(decimal.formattedDose, '2.5');
      expect(decimal.toString(), 'Aspirine 2.5 mg');
    });

    test('toJson keeps whole doses as integers for backward compatibility', () {
      final Medication whole = Medication(
        'Aspirine',
        2.0,
        Unit.mg,
        '/',
        'uid-1',
      );
      final Medication decimal = Medication(
        'Aspirine',
        2.5,
        Unit.mg,
        '/',
        'uid-2',
      );

      final Object? wholeDose = whole.toJson()['dose'];
      final Object? decimalDose = decimal.toJson()['dose'];

      expect(wholeDose, isA<int>());
      expect(wholeDose, 2);
      expect(decimalDose, isA<double>());
      expect(decimalDose, 2.5);
    });

    test('copyWith preserves or replaces decimal doses', () {
      final Medication original = Medication(
        'Aspirine',
        2.5,
        Unit.mg,
        '/',
        'uid-1',
      );

      expect(original.copyWith(name: 'Doliprane').dose, 2.5);
      expect(original.copyWith(dose: 0.125).dose, 0.125);
    });
  });

  group('Medication constructor validation', () {
    // The asserts above are stripped in release builds; the constructor
    // must keep rejecting invalid values in production too.
    test('rejects an empty name', () {
      expect(
        () => Medication('', 500, Unit.mg, '/', 'uid-1'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects a negative dose', () {
      expect(
        () => Medication('Aspirine', -2, Unit.mg, '/', 'uid-1'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects a non-finite dose', () {
      expect(
        () => Medication('Aspirine', double.nan, Unit.mg, '/', 'uid-1'),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => Medication('Aspirine', double.infinity, Unit.mg, '/', 'uid-1'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects a negative list position', () {
      expect(
        () => Medication('Aspirine', 2, Unit.mg, '/', 'uid-1', orderInt: -1),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('accepts zero dose and zero position', () {
      final Medication med = Medication('Aspirine', 0, Unit.mg, '/', 'uid-1');
      expect(med.dose, 0);
    });
  });
}

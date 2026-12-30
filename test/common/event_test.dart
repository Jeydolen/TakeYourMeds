import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:take_your_meds/common/enums/mood.dart';
import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/event.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/mood_event.dart';

void main() {
  final time = DateTime(2026, 12, 19, 8, 30);

  group('Event.escapeCsvField', () {
    test('null becomes an empty field', () {
      expect(Event.escapeCsvField(null), '');
    });

    test('plain text is returned untouched', () {
      expect(Event.escapeCsvField('Aspirine'), 'Aspirine');
    });

    test('integers are stringified without quoting', () {
      expect(Event.escapeCsvField(2), '2');
    });

    test('value containing a comma is wrapped in double quotes', () {
      expect(Event.escapeCsvField('vitamine, C'), '"vitamine, C"');
    });

    test('value containing a double quote doubles it and wraps the field', () {
      expect(Event.escapeCsvField('say "hi"'), '"say ""hi"""');
    });

    test('value containing a newline is wrapped in double quotes', () {
      expect(Event.escapeCsvField('line1\nline2'), '"line1\nline2"');
    });
  });

  group('MedEvent.toCSV', () {
    final med = Medication('Aspirine', 2, Unit.mg, '/', 'uid-1');

    test('row contains exactly one field per header column', () {
      final row = MedEvent(med, 2, time, 'pain').toCSV().split('\n')[0];
      expect(row.split(','), hasLength(Event.headers.length));
    });

    test('every value lands in the column of its own header '
        '(regression: fields used to be shifted positionally)', () {
      final row = MedEvent(med, 2, time, 'pain').toCSV().split('\n')[0];
      final fields = row.split(',');

      expect(fields[0], 'Aspirine'); // name
      expect(fields[1], '2'); // dose
      expect(fields[2], 'mg'); // unit
      expect(fields[3], '/'); // notes
      expect(fields[4], '2'); // quantity — the bug used to shift everything
      expect(fields[5], '08:30'); // time
      expect(fields[6], DateFormat.yMd().format(time)); // date
      expect(fields[7], time.toIso8601String()); // iso8601_date
      expect(fields[8], 'pain'); // reason
    });

    test('the medication uid is never exported', () {
      final row = MedEvent(med, 2, time, 'pain').toCSV();
      expect(row, isNot(contains('uid-1')));
    });

    test('fields containing commas are escaped per RFC 4180', () {
      final commaMed = Medication(
        'Vitamine C, forte',
        1,
        Unit.mg,
        '/',
        'uid-2',
      );
      final row = MedEvent(commaMed, 3, time, null).toCSV().split('\n')[0];

      expect(row.startsWith('"Vitamine C, forte",'), isTrue);
    });
  });

  group('MoodEvent.toCSV', () {
    test('row uses the mood headers and values line up per column', () {
      final row = MoodEvent(Mood.good, time).toCSV().split('\n')[0];
      final fields = row.split(',');

      expect(fields, hasLength(MoodEvent.headers.length));
      expect(fields[0], '1'); // mood value
      expect(fields[1], 'good'); // mood string
      expect(fields[2], DateFormat.yMd().format(time)); // date
      expect(fields[3], '08:30'); // time
      expect(fields[4], time.toIso8601String()); // iso8601_date
    });

    test('csv headers are the mood ones, not the medication ones', () {
      final event = MoodEvent(Mood.good, time);
      expect(event.csvHeaders, MoodEvent.headers);
      expect(Event.escapeCsvField('a,b'), '"a,b"');
    });
  });

  group('MedEvent constructor validation', () {
    // The assert is stripped in release builds: keep the guarantee.
    test('rejects a negative quantity', () {
      final med = Medication('Aspirine', 2, Unit.mg, '/', 'uid-1');
      expect(
        () => MedEvent(med, -1, time, null),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('accepts a zero quantity', () {
      final med = Medication('Aspirine', 2, Unit.mg, '/', 'uid-1');
      final event = MedEvent(med, 0, time, null);
      expect(event.quantity, 0);
    });
  });
}

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:take_your_meds/pages/add_reminder.dart';

const _allDays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

Map<String, bool> noDaySelected() => {for (final day in _allDays) day: false};

Map<String, bool> only(String day) =>
    {for (final d in _allDays) d: d == day};

Map<String, bool> everyDay() => {for (final day in _allDays) day: true};

void main() {
  final time = DateTime(2026, 12, 19, 8, 30);

  group('AddReminderPageState.buildReminderRow', () {
    test('stores booleans as INTEGER (0/1), not bool', () {
      final row = AddReminderPageState.buildReminderRow(
        recurrent: false,
        time: time,
        selectedDays: noDaySelected(),
      );

      expect(row['enabled'], isA<int>());
      expect(row['recurrent'], 0);
    });

    test('non-recurrent reminders get NULL in days, never the string "null"',
        () {
      // Regression: jsonEncode of a missing key used to store the literal
      // string "null" into a TEXT column.
      final row = AddReminderPageState.buildReminderRow(
        recurrent: false,
        time: time,
        selectedDays: only('mon'),
      );

      expect(row['days'], isNull);
    });

    test('recurrent reminder with selected days stores their JSON list', () {
      final row = AddReminderPageState.buildReminderRow(
        recurrent: true,
        time: time,
        selectedDays: only('mon'),
      );

      expect(row['recurrent'], 1);
      expect(jsonDecode(row['days'] as String), ['mon']);
    });

    test('all seven days are stored as a list of their keys', () {
      final row = AddReminderPageState.buildReminderRow(
        recurrent: true,
        time: time,
        selectedDays: everyDay(),
      );

      expect(jsonDecode(row['days'] as String), _allDays);
    });

    test('recurrent reminder without any selected day stores NULL days', () {
      final row = AddReminderPageState.buildReminderRow(
        recurrent: true,
        time: time,
        selectedDays: noDaySelected(),
      );

      expect(row['days'], isNull);
    });

    test('med_uid is only stored when a medication was picked', () {
      final withoutMed = AddReminderPageState.buildReminderRow(
        recurrent: false,
        time: time,
        selectedDays: noDaySelected(),
      );
      expect(withoutMed.containsKey('med_uid'), isFalse);

      final withMed = AddReminderPageState.buildReminderRow(
        recurrent: false,
        time: time,
        selectedDays: noDaySelected(),
        medUid: 'uid-1',
      );
      expect(withMed['med_uid'], 'uid-1');
    });

    test('never produces an all_days key (no such column in the schema)', () {
      // Regression: adding "all_days" made every insert fail with a SQL
      // error because the reminders table has no such column.
      final row = AddReminderPageState.buildReminderRow(
        recurrent: true,
        time: time,
        selectedDays: everyDay(),
      );

      expect(row.containsKey('all_days'), isFalse);
    });

    test('time is stored as ISO-8601', () {
      final row = AddReminderPageState.buildReminderRow(
        recurrent: false,
        time: time,
        selectedDays: noDaySelected(),
      );

      expect(row['time'], time.toIso8601String());
    });
  });
}
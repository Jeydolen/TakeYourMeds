import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:take_your_meds/common/reminder.dart';

const _allDays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

Map<String, bool> noDaySelected() => {for (final day in _allDays) day: false};

Map<String, bool> only(String day) => {for (final d in _allDays) d: d == day};

Map<String, bool> everyDay() => {for (final day in _allDays) day: true};

void main() {
  final time = DateTime(2026, 12, 19, 8, 30);

  group('Reminder.fromSelection', () {
    test('non-recurrent reminders keep an empty day list', () {
      // Even when the UI pre-selects a day (e.g. "mon"), a non-recurrent
      // reminder must not carry it over.
      final reminder = Reminder.fromSelection(
        enabled: true,
        recurrent: false,
        time: time,
        selectedDays: only('mon'),
      );

      expect(reminder.recurrent, isFalse);
      expect(reminder.days, isEmpty);
    });

    test('recurrent reminder stores the selected day keys', () {
      final reminder = Reminder.fromSelection(
        enabled: true,
        recurrent: true,
        time: time,
        selectedDays: only('mon'),
      );

      expect(reminder.days, ['mon']);
    });

    test('recurrent reminder without any day stores an empty list', () {
      final reminder = Reminder.fromSelection(
        enabled: true,
        recurrent: true,
        time: time,
        selectedDays: noDaySelected(),
      );

      expect(reminder.days, isEmpty);
    });

    test('medication uid is only kept when one was picked', () {
      final withoutMed = Reminder.fromSelection(
        enabled: true,
        recurrent: false,
        time: time,
      );
      expect(withoutMed.medUid, isNull);

      final withMed = Reminder.fromSelection(
        enabled: true,
        recurrent: false,
        time: time,
        medUid: 'uid-1',
      );
      expect(withMed.medUid, 'uid-1');
    });
  });

  group('Reminder.toJson (export shape of the reminders table)', () {
    test('enabled/recurrent are stored as INTEGER 0/1, not bool', () {
      final json = Reminder(
        enabled: false,
        recurrent: false,
        time: time,
      ).toJson();

      expect(json['enabled'], isA<int>());
      expect(json['enabled'], 0);
      expect(json['recurrent'], 0);
    });

    test(
      'non-recurrent reminders get NULL in days, never the string "null"',
      () {
        // Regression: jsonEncode of a missing key used to store the literal
        // string "null" into a TEXT column.
        final json = Reminder(
          enabled: true,
          recurrent: false,
          time: time,
          days: const ['mon'],
        ).toJson();

        expect(json['days'], isNull);
      },
    );

    test('recurrent reminder with selected days stores their JSON list', () {
      final json = Reminder(
        enabled: true,
        recurrent: true,
        time: time,
        days: const ['mon'],
      ).toJson();

      expect(json['recurrent'], 1);
      expect(jsonDecode(json['days'] as String), ['mon']);
    });

    test('all seven days are serialized as a list of their keys', () {
      final json = Reminder(
        enabled: true,
        recurrent: true,
        time: time,
        days: _allDays,
      ).toJson();

      expect(jsonDecode(json['days'] as String), _allDays);
    });

    test('med_uid is only present when a medication was picked', () {
      final withoutMed = Reminder(
        enabled: true,
        recurrent: false,
        time: time,
      ).toJson();
      expect(withoutMed['med_uid'], isNull);

      final withMed = Reminder(
        enabled: true,
        recurrent: false,
        time: time,
        medUid: 'uid-1',
      ).toJson();
      expect(withMed['med_uid'], 'uid-1');
    });

    test('time is stored as ISO-8601 and id only when set', () {
      final withoutId = Reminder(
        enabled: true,
        recurrent: false,
        time: time,
      ).toJson();
      expect(withoutId['time'], time.toIso8601String());
      expect(withoutId.containsKey('id'), isFalse);

      final withId = withoutId..['id'] = 7;
      expect(withId['id'], 7);
    });
  });
}

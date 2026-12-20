import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride, TargetPlatform;
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    hide Day; // plugin also exports a `Day` enum; ours is the weekday model
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'package:take_your_meds/common/enums/day.dart';
import 'package:take_your_meds/common/notification.dart';
import 'package:take_your_meds/common/notification_handler.dart';

/// A recorded native `zonedSchedule` call, as the handler makes it.
class _ZonedCall {
  _ZonedCall(Invocation invocation)
      : id = invocation.namedArguments[#id]! as int,
        scheduledDate = invocation.namedArguments[#scheduledDate]! as tz.TZDateTime,
        title = invocation.namedArguments[#title] as String?,
        body = invocation.namedArguments[#body] as String?,
        payload = invocation.namedArguments[#payload] as String?,
        match = invocation.namedArguments[#matchDateTimeComponents];

  final int id;
  final tz.TZDateTime scheduledDate;
  final String? title;
  final String? body;
  final String? payload;
  final DateTimeComponents? match;
}

/// A recorded native `show` call (Linux immediate notifications).
class _ShowCall {
  _ShowCall(Invocation invocation)
      : id = invocation.namedArguments[#id]! as int,
        title = invocation.namedArguments[#title] as String?,
        body = invocation.namedArguments[#body] as String?,
        payload = invocation.namedArguments[#payload] as String?;

  final int id;
  final String? title;
  final String? body;
  final String? payload;
}

/// Fake [FlutterLocalNotificationsPlugin]. The real plugin is a concrete
/// singleton with no test surface, so the _fake implements only what the
/// handler calls ([zonedSchedule], [show], [cancel], [cancelAll]) and routes
/// everything else through [noSuchMethod] — any unexpected native call fails
/// the test loudly instead of silently reaching a platform channel.
class _FakePlugin implements FlutterLocalNotificationsPlugin {
  final List<_ZonedCall> zonedSchedules = <_ZonedCall>[];
  final List<_ShowCall> shows = <_ShowCall>[];
  final Set<int> cancellations = <int>{};
  int cancelAllCalls = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    switch (invocation.memberName) {
      case #zonedSchedule:
        zonedSchedules.add(_ZonedCall(invocation));
        return Future<void>.value();
      case #show:
        shows.add(_ShowCall(invocation));
        return Future<void>.value();
      case #cancel:
        cancellations.add(invocation.namedArguments[#id]! as int);
        return Future<void>.value();
      case #cancelAll:
        cancelAllCalls++;
        return Future<void>.value();
    }

    throw UnsupportedError('Unexpected native call: ${invocation.memberName}');
  }
}

late _FakePlugin _fake;

/// Builds the [Notification] the handler schedules in most scenarios.
Notification _reminder({
  required DateTime time,
  List<Day> days = const <Day>[],
  Object? payload = 'med-uid',
}) {
  return Notification('Med reminder', 'Take your medication',
      time: time, days: days, payload: payload);
}

void main() {
  setUpAll(() {
    tz_data.initializeTimeZones();
    // UTC keeps expected wall-clock math free of DST surprises: TZDateTime
    // built here converts 1:1 with the plain DateTimes produced by the handler.
    tz.setLocalLocation(tz.UTC);
  });

  setUp(() async {
    _fake = _FakePlugin();
    NotificationHandler.plugin = _fake;
    // Start every scenario from a clean registry (and prove cancelAll really
    // clears it: subsequent tests never see "already scheduled").
    await NotificationHandler.cancelAllNotifications();
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  group('normalizeToFuture', () {
    final DateTime now = DateTime(2026, 12, 19, 12, 0);

    test('a future time is returned unchanged', () {
      final DateTime time = DateTime(2026, 12, 25, 8, 30);

      expect(NotificationHandler.normalizeToFuture(time, now: now), time);
    });

    test('an expired time moves to tomorrow at the same wall clock', () {
      final DateTime time = DateTime(2026, 12, 19, 8, 30);

      expect(
        NotificationHandler.normalizeToFuture(time, now: now),
        DateTime(2026, 12, 20, 8, 30),
      );
    });

    test('a time equal to "now" counts as expired and moves to tomorrow', () {
      final DateTime time = DateTime(2026, 12, 19, 12, 0);

      expect(
        NotificationHandler.normalizeToFuture(time, now: now),
        DateTime(2026, 12, 20, 12, 0),
      );
    });

    test('month overflow is normalized by the datetime constructor', () {
      final DateTime time = DateTime(2027, 1, 1, 9, 0);
      final DateTime reference = DateTime(2026, 12, 31, 0, 0);

      expect(
        NotificationHandler.normalizeToFuture(time, now: reference),
        DateTime(2027, 1, 1, 9, 0),
      );
    });
  });

  group('nextWeekdayOccurrence', () {
    test('a selected weekday later today stays on the same day', () {
      final tz.TZDateTime from = tz.TZDateTime(tz.UTC, 2026, 12, 16, 8, 0); // Wed
      // Wednesday is weekDay 3; 09:30 is still today.
      expect(
        NotificationHandler.nextWeekdayOccurrence(
          from: from,
          weekDay: Day.wednesday.weekDay,
          time: DateTime(2026, 1, 1, 9, 30),
        ),
        DateTime(2026, 12, 16, 9, 30),
      );
    });

    test('a weekday occurrence already passed rolls to the next week', () {
      final tz.TZDateTime from = tz.TZDateTime(tz.UTC, 2026, 12, 16, 8, 0); // Wed
      expect(
        NotificationHandler.nextWeekdayOccurrence(
          from: from,
          weekDay: Day.wednesday.weekDay,
          time: DateTime(2026, 1, 1, 7, 30),
        ),
        DateTime(2026, 12, 23, 7, 30),
      );
    });

    test('a future weekday is found on the correct day with the right clock', () {
      final tz.TZDateTime from = tz.TZDateTime(tz.UTC, 2026, 12, 16, 8, 0); // Wed
      final DateTime? result =
          NotificationHandler.nextWeekdayOccurrence(
            from: from,
            weekDay: Day.monday.weekDay,
            time: DateTime(2026, 3, 4, 22, 45),
          ) as DateTime?;

      expect(result!.weekday, Day.monday.weekDay);
      expect(result.hour, 22);
      expect(result.minute, 45);
      expect(result.isAfter(from), isTrue);
      // Dec 16 (Wed) -> next Monday = Dec 21.
      expect(result, DateTime(2026, 12, 21, 22, 45));
    });

    test('year overflow crosses without manual math', () {
      final tz.TZDateTime from = tz.TZDateTime(tz.UTC, 2026, 12, 30, 8, 0); // Wed
      expect(
        NotificationHandler.nextWeekdayOccurrence(
          from: from,
          weekDay: Day.tuesday.weekDay,
          time: DateTime(2026, 1, 1, 8, 0),
        ),
        DateTime(2027, 1, 5, 8, 0), // Tue Jan 5.
      );
    });
  });

  group('nextOccurrences', () {
    final tz.TZDateTime from = tz.TZDateTime(tz.UTC, 2026, 12, 16, 10, 0); // Wed
    final List<int> weekDays = [Day.monday.weekDay, Day.thursday.weekDay];

    test('every selected weekday inside the horizon is expanded', () {
      final List<DateTime> occurrences = NotificationHandler.nextOccurrences(
        from: from,
        weekDays: weekDays,
        time: DateTime(2026, 1, 1, 8, 30),
      );

      // Two weekdays over a 30-day window: at least four full weeks each way,
      // well below the cap. Check structure rather than an exact length so the
      // test survives horizon tweaks while still catching duplicate drops.
      expect(occurrences.length, greaterThanOrEqualTo(8));

      for (final DateTime occurrence in occurrences) {
        expect(occurrence.isAfter(from), isTrue);
        expect(occurrence.weekday, isIn(weekDays));
        expect(occurrence.hour, 8);
        expect(occurrence.minute, 30);
      }

      // Chronological order — the Windows scheduler rejects out-of-order and
      // past dates, so ordering is part of the contract.
      final List<DateTime> sorted = occurrences.toList()..sort();
      expect(occurrences, sorted);
    });

    test('the result is capped at maxExpandedOccurrences', () {
      final List<int> allDays = <int>[
        for (final Day day in Day.values) day.weekDay,
      ];

      final List<DateTime> occurrences = NotificationHandler.nextOccurrences(
        from: from,
        weekDays: allDays,
        time: DateTime(2026, 1, 1, 8, 30),
        horizon: const Duration(days: 400),
      );

      expect(occurrences.length, NotificationHandler.maxExpandedOccurrences);
    });

    test('a single weekday occurrence yields one entry per week', () {
      final List<DateTime> occurrences = NotificationHandler.nextOccurrences(
        from: from,
        weekDays: [Day.wednesday.weekDay],
        time: DateTime(2026, 1, 1, 8, 30),
      );

      expect(occurrences.every((o) => o.weekday == Day.wednesday.weekDay), isTrue);
      // Weekly entries inside a 30-day window + this week's (may be same day):
      expect(occurrences.length, greaterThanOrEqualTo(4));
    });
  });

  group('showNotification (one-shot)', () {
    test('schedules exactly one native alarm in the future', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;

      final DateTime time = tz.TZDateTime.now(tz.local).add(const Duration(hours: 2)).toLocal();
      final bool scheduled = await NotificationHandler.showNotification(
        _reminder(time: time),
        reminderId: 7,
      );

      expect(scheduled, isTrue);
      expect(_fake.zonedSchedules.length, 1);

      final _ZonedCall call = _fake.zonedSchedules.single;
      expect(call.title, 'Med reminder');
      expect(call.payload, 'med-uid');
      expect(call.scheduledDate.year, time.year);
      expect(call.scheduledDate.month, time.month);
      expect(call.scheduledDate.day, time.day);
      expect(call.scheduledDate.hour, time.hour);
      expect(call.scheduledDate.minute, time.minute);

      // The reminder is tracked so cancel/disable/edit target these ids only.
      expect(NotificationHandler.scheduledNotificationIds(7), {call.id});
    });

    test('payloads are stringified for the plugin', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;

      await NotificationHandler.showNotification(
        _reminder(
          time: tz.TZDateTime.now(tz.local).add(const Duration(days: 1)),
          payload: 42,
        ),
        reminderId: 8,
      );

      expect(_fake.zonedSchedules.single.payload, '42');
    });

    test('an expired one-shot is pushed to tomorrow', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;

      final DateTime past = tz.TZDateTime.now(tz.local)
          .subtract(const Duration(days: 2))
          .toLocal();
      await NotificationHandler.showNotification(
        _reminder(time: past),
        reminderId: 9,
      );

      final tz.TZDateTime scheduled = _fake.zonedSchedules.single.scheduledDate;
      expect(scheduled.isAfter(tz.TZDateTime.now(tz.local)), isTrue);
      // Same wall clock, next day.
      expect(scheduled.hour, past.hour);
      expect(scheduled.minute, past.minute);
    });

    test('scheduling twice without cancelling is a no-op', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;

      final DateTime time = tz.TZDateTime.now(tz.local).add(const Duration(days: 3)).toLocal();
      await NotificationHandler.showNotification(_reminder(time: time), reminderId: 10);
      final bool second = await NotificationHandler.showNotification(
        _reminder(time: time),
        reminderId: 10,
      );

      expect(second, isFalse);
      expect(_fake.zonedSchedules.length, 1);
    });

    test('cancelReminder targets only that reminder\'s alarms', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;

      await NotificationHandler.showNotification(
        _reminder(
          time: tz.TZDateTime.now(tz.local).add(const Duration(days: 1)),
        ),
        reminderId: 11,
      );
      await NotificationHandler.showNotification(
        _reminder(
          time: tz.TZDateTime.now(tz.local).add(const Duration(days: 2)),
        ),
        reminderId: 12,
      );

      final Set<int> idsToCancel = NotificationHandler.scheduledNotificationIds(11);
      await NotificationHandler.cancelReminder(11);

      expect(_fake.cancellations, idsToCancel);
      expect(NotificationHandler.scheduledNotificationIds(11), isEmpty);
      // Reminder 12 keeps its alarm untouched.
      expect(_fake.zonedSchedules.length, 2);
    });

    test('cancelAllNotifications clears the registry and native state', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;

      await NotificationHandler.showNotification(
        _reminder(time: tz.TZDateTime.now(tz.local).add(const Duration(days: 1))),
        reminderId: 13,
      );
      expect(NotificationHandler.scheduledNotificationIds(13), isNotEmpty);

      await NotificationHandler.cancelAllNotifications();

      // One extra call beyond the reset each test performs in setUp.
      expect(_fake.cancelAllCalls, 2);
      expect(NotificationHandler.scheduledNotificationIds(13), isEmpty);
    });
  });

  group('showPeriodic (recurrent)', () {
    // Wed Dec 16, 2026 — a fixed anchor so expected dates never depend on the
    // day the test suite happens to run on.
    final tz.TZDateTime anchor = tz.TZDateTime(tz.UTC, 2026, 12, 16, 8, 0);
    final DateTime alarmTime = DateTime(2027, 3, 4, 8, 30);

    test('android gets one repeating alarm per weekday', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      final bool scheduled = await NotificationHandler.showPeriodic(
        _reminder(time: alarmTime, days: const [Day.friday, Day.monday]),
        reminderId: 20,
        now: anchor,
      );

      expect(scheduled, isTrue);
      expect(_fake.zonedSchedules.length, 2);

      // Friday first (Dec 18), then Monday (Dec 21): the next weekday after
      // Wed Dec 16 for each listed day.
      final List<tz.TZDateTime> sorted = _fake.zonedSchedules.map((c) => c.scheduledDate).toList()
        ..sort();
      expect(sorted[0].toIso8601String(), '2026-12-18T08:30:00.000Z');
      expect(sorted[1].toIso8601String(), '2026-12-21T08:30:00.000Z');

      for (final _ZonedCall call in _fake.zonedSchedules) {
        expect(call.match, DateTimeComponents.dayOfWeekAndTime);
      }

      final Set<int> ids = NotificationHandler.scheduledNotificationIds(20);
      expect(ids.length, 2);
    });

    test('windows expands occurrences into one-shot schedules', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;

      await NotificationHandler.showPeriodic(
        _reminder(time: alarmTime, days: const [Day.monday, Day.wednesday]),
        reminderId: 21,
        now: anchor,
      );

      final List<DateTime> expected = NotificationHandler.nextOccurrences(
        from: anchor,
        weekDays: [Day.monday.weekDay, Day.wednesday.weekDay],
        time: alarmTime,
      );

      expect(_fake.zonedSchedules.length, expected.length);
      for (final _ZonedCall call in _fake.zonedSchedules) {
        // Toasts do not repeat natively, so no repetition components here.
        expect(call.match, isNull);
        expect(call.scheduledDate.isAfter(anchor), isTrue);
      }
      expect(NotificationHandler.scheduledNotificationIds(21).length, expected.length);

      // Wed Dec 16 anchor at 08:00 with an 08:30 alarm -> the Wednesday of the
      // same day (still ahead) comes first, then Monday Dec 21, etc.
      final List<String> iso = _fake.zonedSchedules.map((c) => c.scheduledDate.toIso8601String()).toList()..sort();
      expect(iso[0], '2026-12-16T08:30:00.000Z');
      expect(iso[1], '2026-12-21T08:30:00.000Z');
      expect(iso[2], '2026-12-23T08:30:00.000Z');
    });

    test('a recurrent reminder without days schedules nothing', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;

      final bool scheduled = await NotificationHandler.showPeriodic(
        _reminder(time: tz.TZDateTime.now(tz.local).add(const Duration(days: 1))),
        reminderId: 22,
      );

      expect(scheduled, isFalse);
      expect(_fake.zonedSchedules, isEmpty);
    });

    test('scheduling twice without cancelling is a no-op', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      final DateTime time = tz.TZDateTime.now(tz.local).add(const Duration(hours: 1)).toLocal();
      await NotificationHandler.showPeriodic(
        _reminder(time: time, days: const [Day.tuesday]),
        reminderId: 23,
      );
      final bool second = await NotificationHandler.showPeriodic(
        _reminder(time: time, days: const [Day.tuesday]),
        reminderId: 23,
      );

      expect(second, isFalse);
      expect(_fake.zonedSchedules.length, 1);
    });
  });

  // Linux scheduling arms in-process timers and returns without awaiting any
  // native call, so inside a FakeAsync zone nothing must be awaited: pending
  // futures (and their completions) are parked in the fake microtask queue
  // which only flushMicrotasks drains — awaiting them deadlocks. The calls
  // below therefore run bare with synchronous closures, and every queued
  // continuation is drained with an explicit [FakeAsync.flushMicrotasks].
  group('linux (in-process timers)', () {
    test('a future one-shot fires exactly once', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;

      FakeAsync().run((FakeAsync f) {
        NotificationHandler.showNotification(
          _reminder(time: DateTime.now().add(const Duration(minutes: 30))),
          reminderId: 30,
        );

        // Not due yet: no notification may be posted early.
        f.elapse(const Duration(minutes: 15));
        expect(_fake.shows, isEmpty);

        f.elapse(const Duration(hours: 2));
        f.flushMicrotasks();

        expect(_fake.shows.length, 1);
        expect(_fake.shows.single.payload, 'med-uid');
      });
    });

    test('a cancelled one-shot never fires', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;

      FakeAsync().run((FakeAsync f) {
        NotificationHandler.showNotification(
          _reminder(time: DateTime.now().add(const Duration(minutes: 30))),
          reminderId: 31,
        );

        // Registry removal and timer cancellation are synchronous here.
        NotificationHandler.cancelReminder(31);
        f.flushMicrotasks();

        f.elapse(const Duration(hours: 24));
        f.flushMicrotasks();

        expect(_fake.shows, isEmpty);
      });
    });

    test('recurrent Linux reminders keep firing week after week', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;

      FakeAsync().run((FakeAsync f) {
        NotificationHandler.showPeriodic(
          _reminder(
            time: tz.TZDateTime.now(tz.local).add(const Duration(days: 1)).toLocal(),
            days: const [Day.monday, Day.wednesday],
          ),
          reminderId: 32,
        );

        // Both weekdays' first occurrences land within a rolled week and
        // their second ones within two weeks, so at least four shows must fire
        // in 15 virtual days for any run date. The exact expansion arithmetic
        // is pinned by the nextOccurrences tests above; here we only verify
        // that timers stay armed and keep repeating (the old code stopped
        // after a single occurrence).
        f.elapse(const Duration(days: 15));
        f.flushMicrotasks();

        expect(_fake.shows.length, greaterThanOrEqualTo(4));
        for (final _ShowCall call in _fake.shows) {
          expect(call.payload, 'med-uid');
        }
      });
    });
  });
}
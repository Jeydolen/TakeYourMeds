import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:take_your_meds/common/enums/day.dart';
import 'package:take_your_meds/common/notification.dart';
import 'package:take_your_meds/common/notification_handler.dart';

/// A native call recorded on the shared `awesome_notifications` method channel.
class _NativeCall {
  final String method;
  final dynamic arguments;

  const _NativeCall(this.method, this.arguments);
}

/// The fake native end: records every invocation so tests can assert what the
/// handler sent (id, payload shape, calendar fields) without any real plugin.
class _FakeNative {
  final List<_NativeCall> calls = <_NativeCall>[];

  /// Value [createNotification] answers; lets tests exercise "native refused
  /// to schedule" paths.
  bool createResult = true;

  /// When set, [cancelSchedule] throws for this id (stale-id robustness test).
  int? cancelScheduleFailsFor;

  List<_NativeCall> callsTo(String method) =>
      calls.where((call) => call.method == method).toList();

  /// The serialized map of the nth (zero-based) `createNewNotification` call,
  /// with every nested map re-keyed to `String`: the test messenger decodes
  /// arguments as `Map<Object?, Object?>`, which is not castable directly.
  Map<String, dynamic> created(int index) =>
      _stringKeyed(callsTo('createNewNotification')[index].arguments);

  static Map<String, dynamic> _stringKeyed(dynamic value) {
    if (value is Map<Object?, Object?>) {
      return value.map(
        (Object? key, Object? nested) =>
            MapEntry(key.toString(), _retype(nested)),
      );
    }

    throw StateError('Expected a map, got ${value.runtimeType}');
  }

  static dynamic _retype(dynamic value) {
    if (value is Map<Object?, Object?>) {
      return _stringKeyed(value);
    }

    return value;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeNative native;

  const MethodChannel channel = MethodChannel('awesome_notifications');

  setUp(() async {
    native = _FakeNative();

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          native.calls.add(_NativeCall(call.method, call.arguments));

          switch (call.method) {
            case 'createNewNotification':
              return native.createResult;
            case 'cancelSchedule':
              if (native.cancelScheduleFailsFor == call.arguments) {
                throw PlatformException(code: 'gone', message: 'already fired');
              }
              return true;
            default:
              // cancelAllSchedules and friends: acknowledge successfully.
              return true;
          }
        });

    // NotificationHandler keeps static state across tests (scheduled-reminder
    // registry): start every test from a clean slate, exactly like the real
    // startup restore does. The recorded cancelAllSchedules call is filtered
    // out by the assertions below (they only look at specific methods).
    await NotificationHandler.cancelAllNotifications();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Notification reminder({
    String? payload = 'med-uid',
    DateTime? time,
    List<Day>? days,
  }) => Notification('Title', 'Body', payload: payload, time: time, days: days);

  // ---------------------------------------------------------------------------
  // Pure date helper
  // ---------------------------------------------------------------------------

  group('normalizeToFuture', () {
    test('keeps a future time as is', () {
      final DateTime now = DateTime(2026, 6, 15, 8, 0);
      final DateTime time = DateTime(2026, 6, 15, 9, 30);

      expect(NotificationHandler.normalizeToFuture(time, now: now), time);
    });

    test('pushes a stale time to tomorrow at the same wall clock', () {
      final DateTime now = DateTime(2026, 6, 15, 8, 0);
      final DateTime time = DateTime(2026, 6, 14, 9, 30);

      // Tomorrow relative to the reference (now + 1 day), keeping the expired
      // alarm's wall clock — not the day after [time] itself.
      expect(
        NotificationHandler.normalizeToFuture(time, now: now),
        DateTime(2026, 6, 16, 9, 30),
      );
    });

    test('normalizes month/year overflow (Feb 28 -> Mar 1)', () {
      final DateTime now = DateTime(2026, 2, 28, 23, 0);
      final DateTime time = DateTime(2026, 2, 27, 9, 0);

      expect(
        NotificationHandler.normalizeToFuture(time, now: now),
        DateTime(2026, 3, 1, 9, 0),
      );
    });

    test('uses the system clock when no reference is given', () {
      final DateTime now = DateTime.now();
      final DateTime time = now.subtract(const Duration(days: 5));

      final DateTime normalized = NotificationHandler.normalizeToFuture(time);

      // Tomorrow relative to "now", keeping [time]'s wall clock; a midnight
      // boundary crossing shifts the day by one more, which stays acceptable.
      // (duration.inDays truncates, so compare against a two-day window.)
      expect(normalized.isAfter(now), isTrue);
      expect(normalized.hour, time.hour);
      expect(normalized.minute, time.minute);
      expect(normalized.isBefore(now.add(const Duration(days: 2))), isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // One-shot scheduling
  // ---------------------------------------------------------------------------

  group('showNotification', () {
    test('schedules one native notification with a calendar entry', () async {
      final Notification notification = reminder(
        payload: 'uid-42',
        time: DateTime(2030, 1, 15, 8, 30, 45),
      );

      final bool scheduled = await NotificationHandler.showNotification(
        notification,
        reminderId: 7,
      );

      expect(scheduled, isTrue);

      // Exactly one createNotification call (cancelAllSchedules from setUp is
      // filtered out by the method name).
      expect(native.callsTo('createNewNotification'), hasLength(1));

      final Map<String, dynamic> created = native.created(0);

      // Content.
      final Map<String, dynamic> content =
          created['content'] as Map<String, dynamic>;
      expect(content['id'], greaterThan(0));
      expect(content['channelKey'], NotificationHandler.channelKey);
      expect(content['title'], 'Title');
      expect(content['body'], 'Body');

      // awn payloads are maps, not plain strings: the Alarm page reads medUid.
      expect(content['payload'], <String, String?>{'medUid': 'uid-42'});

      // Calendar block (sibling of content).
      final Map<String, dynamic> schedule =
          created['schedule'] as Map<String, dynamic>;
      expect(schedule['year'], 2030);
      expect(schedule['month'], 1);
      expect(schedule['day'], 15);
      expect(schedule['hour'], 8);
      expect(schedule['minute'], 30);
      expect(schedule['repeats'], false);

      // The native id is what cancelReminder has to work with.
      expect(NotificationHandler.scheduledNotificationIds(7), {content['id']});
    });

    test('is a no-op when the reminder is already scheduled', () async {
      final Notification notification = reminder(
        time: DateTime(2030, 2, 1, 9, 0),
      );

      await NotificationHandler.showNotification(notification, reminderId: 9);

      final Set<int> firstIds = NotificationHandler.scheduledNotificationIds(9);

      final bool second = await NotificationHandler.showNotification(
        notification,
        reminderId: 9,
      );

      expect(second, isFalse);
      expect(native.callsTo('createNewNotification'), hasLength(1));
      expect(NotificationHandler.scheduledNotificationIds(9), firstIds);
    });

    test(
      'pushes a stale time into the future instead of dropping it',
      () async {
        final DateTime reference = DateTime.now();
        final Notification notification = reminder(
          time: reference.subtract(const Duration(hours: 2)),
        );

        final bool scheduled = await NotificationHandler.showNotification(
          notification,
          reminderId: 10,
        );

        expect(scheduled, isTrue);

        final Map<String, dynamic> schedule =
            native.created(0)['schedule'] as Map<String, dynamic>;

        // normalizeToFuture moved it to tomorrow's same wall clock.
        expect(schedule['hour'], notification.time.hour);
        expect(schedule['minute'], notification.time.minute);
        expect(schedule['day'], reference.add(const Duration(days: 1)).day);
        expect(schedule['repeats'], false);

        expect(NotificationHandler.scheduledNotificationIds(10), hasLength(1));
      },
    );

    test(
      'does not register a notification native refused to schedule',
      () async {
        native.createResult = false;

        final bool scheduled = await NotificationHandler.showNotification(
          reminder(time: DateTime(2030, 3, 3, 10, 0)),
          reminderId: 11,
        );

        expect(scheduled, isFalse);
        expect(NotificationHandler.scheduledNotificationIds(11), isEmpty);

        // The failed attempt left the slot free: a later call still schedules.
        native.createResult = true;

        final bool retried = await NotificationHandler.showNotification(
          reminder(time: DateTime(2030, 3, 4, 10, 0)),
          reminderId: 11,
        );

        expect(retried, isTrue);
        expect(NotificationHandler.scheduledNotificationIds(11), hasLength(1));
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Weekly scheduling
  // ---------------------------------------------------------------------------

  group('showPeriodic', () {
    test('schedules one repeating entry per selected weekday', () async {
      final Notification notification = reminder(
        time: DateTime(2030, 4, 9, 7, 15, 30),
        days: <Day>[Day.monday, Day.friday],
      );

      final bool scheduled = await NotificationHandler.showPeriodic(
        notification,
        reminderId: 20,
      );

      expect(scheduled, isTrue);

      expect(native.callsTo('createNewNotification'), hasLength(2));

      final List<Map<String, dynamic>> created = <Map<String, dynamic>>[
        for (int i = 0; i < native.callsTo('createNewNotification').length; i++)
          native.created(i),
      ];

      for (final Map<String, dynamic> entry in created) {
        final Map<String, dynamic> content =
            entry['content'] as Map<String, dynamic>;
        expect(content['channelKey'], NotificationHandler.channelKey);
        expect(content['payload'], <String, String?>{'medUid': 'med-uid'});

        final Map<String, dynamic> schedule =
            entry['schedule'] as Map<String, dynamic>;
        expect(schedule['repeats'], true);
        expect(schedule['hour'], 7);
        expect(schedule['minute'], 15);
      }

      // One weekly schedule per weekday: Monday and Friday.
      final List<int> weekdays =
          created
              .map(
                (entry) =>
                    (entry['schedule'] as Map<String, dynamic>)['weekday'],
              )
              .cast<int>()
              .toList()
            ..sort();
      expect(weekdays, <int>[Day.monday.weekDay, Day.friday.weekDay]);

      expect(NotificationHandler.scheduledNotificationIds(20), hasLength(2));
    });

    test('is a no-op when the reminder is already scheduled', () async {
      await NotificationHandler.showPeriodic(
        reminder(days: <Day>[Day.tuesday]),
        reminderId: 21,
      );

      final bool second = await NotificationHandler.showPeriodic(
        reminder(days: <Day>[Day.tuesday, Day.sunday]),
        reminderId: 21,
      );

      expect(second, isFalse);
      expect(native.callsTo('createNewNotification'), hasLength(1));
    });

    test('refuses a recurrent reminder with no selected day', () async {
      final bool scheduled = await NotificationHandler.showPeriodic(
        reminder(), // periodicDays defaults to empty
        reminderId: 22,
      );

      expect(scheduled, isFalse);
      expect(native.callsTo('createNewNotification'), isEmpty);
      expect(NotificationHandler.scheduledNotificationIds(22), isEmpty);
    });
  });

  // ---------------------------------------------------------------------------
  // Cancellation
  // ---------------------------------------------------------------------------

  group('cancelReminder', () {
    test('cancels only that reminder\'s schedules, not others\'', () async {
      await NotificationHandler.showNotification(
        reminder(time: DateTime(2030, 5, 1, 8, 0)),
        reminderId: 30,
      );
      await NotificationHandler.showPeriodic(
        reminder(days: <Day>[Day.wednesday]),
        reminderId: 31,
      );

      final Set<int> idsToCancel = NotificationHandler.scheduledNotificationIds(
        30,
      );

      await NotificationHandler.cancelReminder(30);

      final List<dynamic> cancelledIds = native
          .callsTo('cancelSchedule')
          .map((call) => call.arguments)
          .toList();

      expect(cancelledIds, containsAll(idsToCancel));
      expect(cancelledIds.length, idsToCancel.length);

      expect(NotificationHandler.scheduledNotificationIds(30), isEmpty);
      expect(NotificationHandler.scheduledNotificationIds(31), isNotEmpty);
    });

    test('tolerates a stale id the native side refuses to cancel', () async {
      await NotificationHandler.showNotification(
        reminder(time: DateTime(2030, 6, 1, 8, 0)),
        reminderId: 40,
      );

      final int id = NotificationHandler.scheduledNotificationIds(40).first;
      native.cancelScheduleFailsFor = id;

      // Must not throw and must still drop the reminder from the registry.
      await NotificationHandler.cancelReminder(40);

      expect(NotificationHandler.scheduledNotificationIds(40), isEmpty);
    });
  });

  group('cancelAllNotifications', () {
    test(
      'clears every tracked reminder and asks native to clear schedules',
      () async {
        await NotificationHandler.showNotification(
          reminder(time: DateTime(2030, 7, 1, 8, 0)),
          reminderId: 50,
        );
        await NotificationHandler.showPeriodic(
          reminder(days: <Day>[Day.saturday]),
          reminderId: 51,
        );

        expect(NotificationHandler.scheduledNotificationIds(50), isNotEmpty);
        expect(NotificationHandler.scheduledNotificationIds(51), isNotEmpty);

        await NotificationHandler.cancelAllNotifications();

        // setUp's clean-slate call already recorded one; this is the explicit
        // one — assert it actually reached native rather than an exact count.
        expect(native.callsTo('cancelAllSchedules'), isNotEmpty);
        expect(NotificationHandler.scheduledNotificationIds(50), isEmpty);
        expect(NotificationHandler.scheduledNotificationIds(51), isEmpty);

        // A fresh schedule for a previously tracked id is accepted again.
        final bool scheduled = await NotificationHandler.showNotification(
          reminder(time: DateTime(2030, 8, 1, 8, 0)),
          reminderId: 50,
        );

        expect(scheduled, isTrue);
      },
    );
  });
}

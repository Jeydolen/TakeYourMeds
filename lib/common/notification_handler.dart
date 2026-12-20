import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show
        defaultTargetPlatform,
        TargetPlatform,
        debugPrint,
        visibleForTesting;

import 'package:timezone/timezone.dart' as tz;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'notification.dart';

/// Schedules the local notifications that back medication reminders.
///
/// Scheduling behaviour per platform (see also `main()`, where the plugin is
/// initialized):
///
///  * **Android** — native alarms through AlarmManager (inexact, so no
///    exact-alarm permission is needed). Recurring alarms use one repeating
///    notification per selected weekday ([DateTimeComponents.dayOfWeekAndTime]);
///    they survive app restarts and device reboots. The `POST_NOTIFICATIONS`
///    runtime permission is requested at startup on Android 13+.
///  * **Windows** — toast notifications with a system scheduler. The plugin
///    does not repeat toasts, so recurring reminders are expanded into
///    individual one-shot schedules covering a rolling [_horizon] window that
///    gets refreshed on every app start (see [restoreScheduledReminders]).
///  * **Linux** — immediate notifications only: the plugin ships no scheduler
///    for Linux, so occurrences are armed with in-process timers and fire while
///    the app is running. The window is re-armed from the database at every
///    start; closing the app means upcoming reminders are not delivered until
///    the next launch.
///
/// Scheduled notification ids are tracked per reminder so a single reminder can
/// be cancelled exactly (disable / delete / edit) without touching other
/// alarms. Every scheduling method is properly awaited: the old
/// `static void ... async` fire-and-forget shape raced with startup restore and
/// swallowed failures silently, which is why reminders used to never fire.
class NotificationHandler {
  // ---------------------------------------------------------------------------
  // Platform scheduling policy
  // ---------------------------------------------------------------------------

  /// Rolling window used to expand recurring reminders into one-shot entries
  /// on platforms without native repetition (Windows toasts, Linux timers).
  @visibleForTesting
  static const Duration horizon = Duration(days: 30);

  /// Safety cap for expansions (never hit in practice: a full week of weekdays
  /// inside the horizon yields at most ~5 entries per weekday anyway).
  @visibleForTesting
  static const int maxExpandedOccurrences = 45;

  // ---------------------------------------------------------------------------
  // Plugin + registry state
  // ---------------------------------------------------------------------------

  /// The plugin used for native calls. A plain static so production code can
  /// treat it as read-only while tests can swap in a fake (see the handler
  /// test file). Production: set once at startup before any scheduling.
  static FlutterLocalNotificationsPlugin plugin =
      FlutterLocalNotificationsPlugin();

  /// reminder id -> native notification ids currently scheduled for it.
  static final Map<int, Set<int>> _scheduledByReminder = <int, Set<int>>{};

  /// reminder id -> in-process timers used on Linux (no OS-level scheduler).
  static final Map<int, List<Timer>> _linuxTimers = <int, List<Timer>>{};

  /// Monotonic id generator: notification ids stay unique for the whole
  /// session even after cancellations. The old implementation reused list
  /// lengths as ids, which mismatched pending notifications after cancelAll —
  /// dedup failed and duplicate alarms piled up.
  static int _idCounter = 0;

  /// Ids currently registered for [reminderId] (empty when nothing is armed).
  static Set<int> scheduledNotificationIds(int reminderId) {
    return _scheduledByReminder[reminderId]?.toSet() ?? const <int>{};
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  /// Cancels every scheduled notification: native pending toasts/alarms plus
  /// the in-process tracking (ids and Linux timers). Used at startup before
  /// reminders are restored from the database, so a restore always rebuilds
  /// from a clean slate (Android persists alarms across restarts otherwise).
  static Future<void> cancelAllNotifications() async {
    for (final List<Timer> timers in _linuxTimers.values) {
      for (final Timer timer in timers) {
        timer.cancel();
      }
    }

    _scheduledByReminder.clear();
    _linuxTimers.clear();

    await plugin.cancelAll();
  }

  /// Cancels only the notifications belonging to [reminderId] (toggling a
  /// reminder off, deleting it, or rescheduling it after an edit). Other
  /// reminders are untouched.
  static Future<void> cancelReminder(int reminderId) async {
    final Set<int>? ids = _scheduledByReminder.remove(reminderId);

    for (final Timer timer in (_linuxTimers.remove(reminderId) ?? const <Timer>[])) {
      timer.cancel();
    }

    if (ids == null || ids.isEmpty) {
      return;
    }

    for (final int id in ids) {
      try {
        await plugin.cancel(id: id);
      } catch (error) {
        // A stale id (already delivered, or registered only on Linux where no
        // native id exists) is not a failure worth crashing restore over.
        debugPrint('Failed to cancel notification $id: $error');
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Scheduling
  // ---------------------------------------------------------------------------

  /// Schedules [notification] as a single alarm at its own time (pushed into
  /// the future when stale, see [normalizeToFuture]). The reminder is tracked
  /// under [reminderId]; calling this again for the same reminder without a
  /// preceding [cancelReminder] is a no-op — callers re-schedule edited or
  /// re-enabled reminders by cancelling first, which keeps duplicate alarms
  /// from stacking up.
  static Future<bool> showNotification(
    Notification notification, {
    required int reminderId,
  }) async {
    if (_isScheduled(reminderId)) {
      debugPrint('Reminder $reminderId is already scheduled; skipping.');
      return false;
    }

    final DateTime when = normalizeToFuture(notification.time);

    if (defaultTargetPlatform == TargetPlatform.linux) {
      // No OS scheduler: arm an in-process timer instead.
      _armLinuxTimer(reminderId, notification, when);
      return true;
    }

    final int id = _nextNotificationId();

    await plugin.zonedSchedule(
      id: id,
      title: notification.title,
      body: notification.body,
      scheduledDate: _scheduledAt(when),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: _notificationDetails(),
      payload: _payload(notification),
    );

    _register(reminderId, id);
    return true;
  }

  /// Schedules [notification] once per selected weekday in [periodicDays].
  /// Android gets one repeating alarm per weekday (native repetition — no
  /// horizon needed); Windows and Linux get every occurrence inside
  /// [_horizon], refreshed at each app start. Same idempotency rules as
  /// [showNotification]: cancel the reminder first to change its schedule.
  ///
  /// [now] overrides "the current time" (used by tests to stay deterministic);
  /// production callers never pass it.
  static Future<bool> showPeriodic(
    Notification notification, {
    required int reminderId,
    @visibleForTesting tz.TZDateTime? now,
  }) async {
    if (_isScheduled(reminderId)) {
      debugPrint('Reminder $reminderId is already scheduled; skipping.');
      return false;
    }

    final List<int> weekDays = notification.periodicDays
        .map((day) => day.weekDay)
        .toList();

    if (weekDays.isEmpty) {
      // Recurrent without any selected day: nothing meaningful to fire.
      debugPrint('Recurrent reminder $reminderId has no active days; not scheduled.');
      return false;
    }

    final TargetPlatform platform = defaultTargetPlatform;
    final tz.TZDateTime anchored = now ?? tz.TZDateTime.now(tz.local);

    if (platform == TargetPlatform.android) {
      await _showPeriodicAndroid(notification, reminderId, weekDays, anchored);
    } else if (platform == TargetPlatform.windows ||
        platform == TargetPlatform.linux) {
      // Windows has no repeating toasts and Linux no scheduler at all: expand
      // every occurrence inside the horizon ourselves.
      await _showPeriodicExpanded(notification, reminderId, weekDays, anchored);
    } else {
      debugPrint(
        'Unsupported platform $platform for medication reminders; '
        'reminder $reminderId was not scheduled.',
      );
      return false;
    }

    return true;
  }

  // ---------------------------------------------------------------------------
  // Platform branches
  // ---------------------------------------------------------------------------

  /// One repeating Android alarm per selected weekday. The alarm repeats
  /// indefinitely, so a single future anchor datetime is enough — but it must
  /// still be in the future, or AlarmManager would fire it immediately.
  static Future<void> _showPeriodicAndroid(
    Notification notification,
    int reminderId,
    List<int> weekDays,
    tz.TZDateTime now,
  ) async {
    for (final int weekDay in weekDays) {
      final DateTime first = nextWeekdayOccurrence(
        from: now,
        weekDay: weekDay,
        time: notification.time,
      );

      final int id = _nextNotificationId();

      await plugin.zonedSchedule(
        id: id,
        title: notification.title,
        body: notification.body,
        scheduledDate: _scheduledAt(first),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: _notificationDetails(),
        payload: _payload(notification),
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );

      _register(reminderId, id);
    }
  }

  /// Expands [notification] into every occurrence inside [_horizon] and
  /// schedules each one as its own entry (Windows scheduler / Linux timers).
  static Future<void> _showPeriodicExpanded(
    Notification notification,
    int reminderId,
    List<int> weekDays,
    tz.TZDateTime now,
  ) async {
    for (final DateTime when in nextOccurrences(
      from: now,
      weekDays: weekDays,
      time: notification.time,
    )) {
      if (defaultTargetPlatform == TargetPlatform.linux) {
        _armLinuxTimer(reminderId, notification, when);
      } else {
        final int id = _nextNotificationId();

        await plugin.zonedSchedule(
          id: id,
          title: notification.title,
          body: notification.body,
          scheduledDate: _scheduledAt(when),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          notificationDetails: _notificationDetails(),
          payload: _payload(notification),
        );

        _register(reminderId, id);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Pure date helpers (unit-tested without any plugin interaction)
  // ---------------------------------------------------------------------------

  /// First datetime on [weekDay] at [time]'s wall clock that is strictly after
  /// [from]. Occurrences computed this way are always in the future, which the
  /// Windows scheduler requires and Android repetition anchors to.
  @visibleForTesting
  static DateTime nextWeekdayOccurrence({
    required tz.TZDateTime from,
    required int weekDay,
    required DateTime time,
  }) {
    // `date + offset` uses the DateTime constructor's day-overflow normalization
    // (e.g. Dec 30 + 7 lands on Jan 6 without manual month math).
    final DateTime candidate = DateTime(
      from.year,
      from.month,
      from.day + ((weekDay - from.weekday + 7) % 7),
      time.hour,
      time.minute,
      time.second,
    );

    // [candidate] carries wall-clock fields while [from] is a TZDateTime with
    // an absolute instant. Comparing them naively (`candidate.isAfter(from)`)
    // would interpret candidate through the host machine's timezone, so the
    // very same reminder could land on a different day depending on where the
    // app runs. Build candidate as an instant in [from]'s own location instead.
    final tz.TZDateTime candidateAtFrom = _scheduledAt(candidate, location: from.location);

    return candidateAtFrom.isAfter(from) ? candidate : candidate.add(const Duration(days: 7));
  }

  /// Every occurrence of [time]'s wall clock on any of [weekDays] from now up
  /// to [_horizon], sorted chronologically and capped at
  /// [maxExpandedOccurrences]. Each entry is strictly in the future, safe for
  /// both Windows (rejects past schedules) and Android one-shot semantics.
  @visibleForTesting
  static List<DateTime> nextOccurrences({
    required tz.TZDateTime from,
    required List<int> weekDays,
    required DateTime time,
    Duration horizon = NotificationHandler.horizon,
  }) {
    final List<DateTime> occurrences = <DateTime>[];
    final DateTime limit = from.add(horizon);

    for (final int weekDay in weekDays) {
      DateTime occurrence = nextWeekdayOccurrence(
        from: from,
        weekDay: weekDay,
        time: time,
      );

      while (!occurrence.isAfter(limit)) {
        occurrences.add(occurrence);
        occurrence = occurrence.add(const Duration(days: 7));
      }
    }

    occurrences.sort((a, b) => a.compareTo(b));

    if (occurrences.length > maxExpandedOccurrences) {
      return occurrences.sublist(0, maxExpandedOccurrences);
    }

    return occurrences;
  }

  /// Stale one-shot alarms (whose datetime already passed — e.g. restored at
  /// app start after the alarm went off while closed) are pushed to tomorrow's
  /// same wall clock: the same behaviour the reminder list applies when an
  /// expired alarm is re-enabled. Keeps Windows from rejecting them and Android
  /// from firing them instantly.
  @visibleForTesting
  static DateTime normalizeToFuture(DateTime time, {DateTime? now}) {
    final DateTime reference = now ?? DateTime.now();

    if (reference.isBefore(time)) {
      // Still in the future: keep as is.
      return time;
    }

    // Expired wall clock: push to tomorrow. Day arithmetic through the
    // constructor normalizes month/year overflow (Feb 28 + 1 → Mar 1).
    return DateTime(
      reference.year,
      reference.month,
      reference.day + 1,
      time.hour,
      time.minute,
      time.second,
    );
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  static bool _isScheduled(int reminderId) {
    return _scheduledByReminder.containsKey(reminderId) ||
        _linuxTimers.containsKey(reminderId);
  }

  static void _register(int reminderId, int notificationId) {
    (_scheduledByReminder[reminderId] ??= <int>{}).add(notificationId);
  }

  static int _nextNotificationId() => ++_idCounter;

  /// Builds the [tz.TZDateTime] that puts [when]'s wall-clock fields at
  /// [location]. Unlike round-tripping through ISO-8601 (`TZDateTime.parse`),
  /// which interprets offset-less strings in the host machine's timezone, the
  /// constructor reads the fields against the given location (offset and DST
  /// included). Every scheduled instant is therefore identical no matter which
  /// timezone the app — or its test runner — happens to run in.
  static tz.TZDateTime _scheduledAt(DateTime when, {tz.Location? location}) {
    final tz.Location at = location ?? tz.local;

    return tz.TZDateTime(
      at,
      when.year,
      when.month,
      when.day,
      when.hour,
      when.minute,
      when.second,
      when.millisecond,
    );
  }

  /// Payload travels as a plain string: the Alarm page casts it back to
  /// String, and Windows requires exactly that shape.
  static String? _payload(Notification notification) {
    return notification.payload?.toString();
  }

  static NotificationDetails _notificationDetails() {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'com.jeydolen.take_your_meds',
        'User reminder',
        importance: Importance.high,
        priority: Priority.high,
        autoCancel: true,
        showWhen: true,
        visibility: NotificationVisibility.private,
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,
        ticker: 'ticker',
        additionalFlags: Int32List.fromList(<int>[4]),
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
      // Windows toasts work without custom details; leaving them out lets the
      // system fall back to the app identity for icon/audio.
      windows: const WindowsNotificationDetails(),
    );
  }

  /// Linux has no OS-level notification scheduler in the plugin (only
  /// immediate `show`), so each occurrence becomes an in-process timer. The
  /// timer fires [plugin.show] while the app runs; restarting the app re-arms
  /// the window from the database. Liveness is tracked through [_linuxTimers]
  /// rather than native ids, since there are none to cancel.
  static void _armLinuxTimer(
    int reminderId,
    Notification notification,
    DateTime when,
  ) {
    final Duration delay = when.difference(DateTime.now());

    if (delay <= Duration.zero) {
      // Stale occurrence inside the expansion: drop it.
      return;
    }

    (_linuxTimers[reminderId] ??= <Timer>[]).add(
      Timer(delay, () async {
        try {
          await plugin.show(
            id: _nextNotificationId(),
            title: notification.title,
            body: notification.body,
            payload: _payload(notification),
          );
        } catch (error) {
          debugPrint('Linux reminder $reminderId failed to fire: $error');
        }
      }),
    );
  }
}
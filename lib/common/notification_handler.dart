import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:awesome_notifications_schedules/awesome_notifications_schedules.dart';
import 'package:flutter/foundation.dart'
    show
        debugPrint,
        visibleForTesting;

import 'notification.dart';

/// Schedules the local notifications that back medication reminders.
///
/// All platforms go through a single path: `AwesomeNotifications` handles the
/// native presentation layer (Android alarms, Windows toasts, Linux desktop
/// notifications) and `awesome_notifications_schedules` adds calendar-based
/// scheduling on top of it, so recurring reminders survive app restarts — no
/// in-process timers, and on Linux/Windows a keeper process re-fires them even
/// while the app is closed (GNOME session startup re-arms it via the XDG
/// autostart entry written when a schedule is saved).
///
/// Per platform:
///
///  * **Android** — native scheduled notifications through the schedules
///    plugin's receivers; recurring alarms repeat weekly per selected weekday
///    and survive reboots (RefreshSchedulesReceiver re-arms them). The
///    `POST_NOTIFICATIONS` runtime permission is requested at startup.
///  * **Windows/Linux/macOS** — native calendar scheduling with a persistent
///    keeper process that fires the reminder whether or not the app is open.
///
/// Scheduled notification ids are tracked per reminder so a single reminder can
/// be cancelled exactly (disable / delete / edit) without touching other
/// alarms. Every scheduling method is properly awaited: the old
/// `static void ... async` fire-and-forget shape raced with startup restore and
/// swallowed failures silently, which is why reminders used to never fire.
class NotificationHandler {
  // ---------------------------------------------------------------------------
  // Channel
  // ---------------------------------------------------------------------------

  /// The single notification channel every reminder is posted through. Kept
  /// identical to the old `flutter_local_notifications` channel id so Android
  /// users keep their per-channel settings (and existing schedules' channel
  /// key stays meaningful across the upgrade — though restore rewrites them).
  static const String channelKey = 'com.jeydolen.take_your_meds';

  // ---------------------------------------------------------------------------
  // Registry state
  // ---------------------------------------------------------------------------

  /// reminder id -> native notification ids currently scheduled for it.
  static final Map<int, Set<int>> _scheduledByReminder = <int, Set<int>>{};

  /// Ids currently registered for [reminderId] (empty when nothing is armed).
  static Set<int> scheduledNotificationIds(int reminderId) {
    return _scheduledByReminder[reminderId]?.toSet() ?? const <int>{};
  }

  /// Monotonic id generator: notification ids stay unique for the whole
  /// session even after cancellations. The old implementation reused list
  /// lengths as ids, which mismatched pending notifications after cancelAll —
  /// dedup failed and duplicate alarms piled up.
  static int _idCounter = 0;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  /// Cancels every scheduled notification, native side included. Used at
  /// startup before reminders are restored from the database, so a restore
  /// always rebuilds from a clean slate (Android/Linux persist schedules
  /// across restarts otherwise). Delivered notifications in the tray are
  /// untouched — they were never pending to begin with.
  static Future<void> cancelAllNotifications() async {
    _scheduledByReminder.clear();

    try {
      await AwesomeNotificationsSchedules().cancelAllSchedules();
    } catch (error) {
      debugPrint('Failed to cancel all schedules: $error');
    }
  }

  /// Cancels only the notifications belonging to [reminderId] (toggling a
  /// reminder off, deleting it, or rescheduling it after an edit). Other
  /// reminders are untouched.
  static Future<void> cancelReminder(int reminderId) async {
    final Set<int>? ids = _scheduledByReminder.remove(reminderId);

    if (ids == null || ids.isEmpty) {
      return;
    }

    for (final int id in ids) {
      try {
        await AwesomeNotificationsSchedules().cancelSchedule(id);
      } catch (error) {
        // A stale id (already delivered, or registered only in a previous
        // session) is not a failure worth crashing restore over.
        debugPrint('Failed to cancel schedule $id: $error');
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
    final int id = _nextNotificationId();

    final bool created = await _create(
      id: id,
      notification: notification,
      calendar: NotificationCalendar(
        year: when.year,
        month: when.month,
        day: when.day,
        hour: when.hour,
        minute: when.minute,
        second: when.second,
        // Old behaviour: inexact, doze-friendly delivery that needs no
        // exact-alarm consent on Android 12+.
        allowWhileIdle: true,
        preciseAlarm: false,
      ),
    );

    if (created) {
      _register(reminderId, id);
    }

    return created;
  }

  /// Schedules [notification] once per selected weekday in [periodicDays]: one
  /// native repeating weekly schedule per day ([NotificationCalendar.weekday],
  /// repeats), so nothing needs to be expanded into occurrences and every fire
  /// is computed by the OS/keeper from wall-clock fields alone. Same idempotency
  /// rules as [showNotification]: cancel the reminder first to change its
  /// schedule.
  static Future<bool> showPeriodic(
    Notification notification, {
    required int reminderId,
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

    int failures = 0;

    for (final int weekDay in weekDays) {
      final int id = _nextNotificationId();

      final bool created = await _create(
        id: id,
        notification: notification,
        calendar: NotificationCalendar(
          weekday: weekDay,
          hour: notification.time.hour,
          minute: notification.time.minute,
          second: notification.time.second,
          repeats: true,
          allowWhileIdle: true,
          preciseAlarm: false,
        ),
      );

      if (created) {
        _register(reminderId, id);
      } else {
        failures++;
      }
    }

    // One weekly schedule per selected weekday: only report success when all
    // of them were created natively.
    return failures == 0;
  }

  /// Pure date helper: stale one-shot alarms (whose datetime already passed —
  /// e.g. restored at app start after the alarm went off while closed) are
  /// pushed to tomorrow's same wall clock, mirroring what the reminder list
  /// does when an expired alarm is re-enabled. Prevents Linux/Windows from
  /// dropping a past schedule and Android from firing it instantly.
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

  /// Builds the notification (title/body/channel/payload) and hands it to
  /// `createNotification` together with its [calendar] schedule. The payload
  /// travels as a `Map<String, String?>` — awesome_notifications requires that
  /// shape — carrying the medication uid the Alarm page needs.
  static Future<bool> _create({
    required int id,
    required Notification notification,
    required NotificationCalendar calendar,
  }) async {
    return await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: id,
        channelKey: channelKey,
        title: notification.title,
        body: notification.body,
        payload: _payload(notification),
        autoDismissible: true,
        wakeUpScreen: true,
        fullScreenIntent: true,
      ),
      extensions: <NotificationExtension>[calendar],
    );
  }

  static bool _isScheduled(int reminderId) {
    return _scheduledByReminder.containsKey(reminderId);
  }

  static void _register(int reminderId, int notificationId) {
    (_scheduledByReminder[reminderId] ??= <int>{}).add(notificationId);
  }

  static int _nextNotificationId() => ++_idCounter;

  /// awn payloads are `Map<String, String?>`: the Alarm page looks up the
  /// medication by this uid (the old flnp payload was that string itself).
  static Map<String, String?>? _payload(Notification notification) {
    if (notification.payload == null) {
      return null;
    }

    return <String, String?>{'medUid': notification.payload.toString()};
  }
}
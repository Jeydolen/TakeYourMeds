import 'dart:developer';

import 'package:material_ui/material_ui.dart' hide Notification;

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/enums/day.dart';
import 'package:take_your_meds/common/notification.dart';
import 'package:take_your_meds/common/notification_handler.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/reminder.dart';
import 'package:take_your_meds/data/repositories.dart';

import 'package:take_your_meds/pages/home.dart';
import 'package:take_your_meds/pages/misc.dart';
import 'package:take_your_meds/pages/reminders.dart';
import 'package:take_your_meds/pages/summary.dart';
import 'package:take_your_meds/widgets/navigation_bar.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();

  /// Schedules [reminder] as a local notification, using the medication name
  /// in the notification body when one is attached. Disabled reminders are
  /// never scheduled — callers that disable a reminder must cancel its alarms
  /// through [NotificationHandler.cancelReminder] instead. Returns whether a
  /// schedule was actually created (false for disabled or already-tracked
  /// reminders, true otherwise).
  static Future<bool> scheduleReminder(Reminder reminder) async {
    log("scheduling new reminder");

    if (!reminder.enabled) {
      return false;
    }

    String? medName;
    if (reminder.medUid != null) {
      Medication? med = await MedRepository.byUid(reminder.medUid!);

      if (med != null) {
        medName = "${med.name} ${med.formattedDose} x ${med.unit.string}";
      }
    }

    final int reminderId = reminder.id ?? -1;

    String title = "med_reminder".tr();
    String body = "reminder_take".tr(args: [medName ??= "medication".tr()]);

    if (medName != "medication".tr()) {
      body += "\n ${"tap_to_add_to_summary".tr()}";
    }

    // Includes false and null
    if (!reminder.recurrent) {
      Notification notification = Notification(
        title,
        body,
        time: reminder.time,
        payload: reminder.medUid,
      );
      return NotificationHandler.showNotification(
        notification,
        reminderId: reminderId,
      );
    }

    // Legacy rows occasionally carry day keys that no longer exist in the
    // enum; drop them instead of crashing a startup restore on them. If every
    // key is unknown the notification ends up with no active days and the
    // handler logs that nothing was scheduled.
    Notification notification = Notification(
      title,
      body,
      time: reminder.time,
      days: reminder.days.map(Day.fromString).nonNulls.toList(),
      payload: reminder.medUid,
    );

    return NotificationHandler.showPeriodic(
      notification,
      reminderId: reminderId,
    );
  }

  /// Re-schedules every enabled reminder (one-shot or recurrent) and cancels
  /// the ones that were disabled. Called at startup after the notifications
  /// plugin is initialized; kept in sync with the reminders table only. A
  /// per-reminder failure is logged instead of aborting the whole restore, so
  /// one broken alarm cannot take down the rest.
  static Future<void> restoreScheduledReminders() async {
    log("restoring scheduled reminders");

    try {
      await NotificationHandler.cancelAllNotifications();

      for (Reminder reminder in await ReminderRepository.getAll()) {
        if (!reminder.enabled) {
          // Disabled alarms are simply not scheduled: cancelAll above has
          // already dropped any previously delivered notification.
          continue;
        }

        try {
          await scheduleReminder(reminder);
        } catch (error) {
          log("failed to restore reminder ${reminder.id}: $error");
        }
      }
    } catch (error) {
      log("failed to restore scheduled reminders: $error");
    }
  }
}

class _AppState extends State<App> {
  int _selectedId = 0;
  final Set<int> _loadedTabs = <int>{0};
  final GlobalKey<SummaryPageState> _summaryKey = GlobalKey<SummaryPageState>();
  final GlobalKey<RemindersPageState> _remindersKey =
      GlobalKey<RemindersPageState>();
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = <Widget>[
      const HomePage(),
      SummaryPage(key: _summaryKey),
      RemindersPage(key: _remindersKey),
      const MiscPage(),
    ];
  }

  void change(int index) {
    if (index == _selectedId) {
      return;
    }

    setState(() {
      _selectedId = index;
      _loadedTabs.add(index);
    });

    // Tab pages now stay alive (and keep scroll/selection state), so data that
    // can change from another tab must be refreshed when the tab is revisited.
    if (index == 1) {
      _summaryKey.currentState?.refresh();
    } else if (index == 2) {
      _remindersKey.currentState?.reloadPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedId,
        children: <Widget>[
          for (int i = 0; i < _pages.length; i++)
            if (_loadedTabs.contains(i)) _pages[i] else const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: AppNavigationBar(
        currentIndex: _selectedId,
        onDestinationSelected: change,
      ),
    );
  }
}

import 'dart:developer';

import 'package:material_ui/material_ui.dart' hide NavigationBar, Notification;

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/enums/day.dart';
import 'package:take_your_meds/common/notification.dart';
import 'package:take_your_meds/common/notification_handler.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/reminder.dart';
import 'package:take_your_meds/data/repositories.dart';

import 'package:take_your_meds/pages/home.dart';
import 'package:take_your_meds/pages/misc.dart';
//import 'package:take_your_meds/pages/reminders.dart';

import 'package:take_your_meds/pages/summary.dart';
import 'package:take_your_meds/widgets/navigation_bar.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();

  /// Schedules [reminder] as a local notification, using the medication name
  /// in the notification body when one is attached.
  static Future<bool> sheduleReminder(Reminder reminder) async {
    log("scheduling new reminder");

    String? medName;
    if (reminder.medUid != null) {
      Medication? med = await MedRepository.byUid(reminder.medUid!);

      if (med != null) {
        medName = "${med.name} ${med.dose} x ${med.unit.string}";
      }
    }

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
      NotificationHandler.showNotification(notification);
      return false;
    }

    Notification notification = Notification(
      title,
      body,
      time: reminder.time,
      days: reminder.days.map((day) => Day.fromString(day)!).toList(),
      payload: reminder.medUid,
    );

    NotificationHandler.showPeriodicNotification(notification);
    return true;
  }

  /// Re-schedules every enabled reminder (one-shot or recurrent) and cancels
  /// the ones that were disabled. Called from startup paths (see
  /// [MiscPage]); kept in sync with the reminders table only.
  static Future<void> restoreScheduledReminders() async {
    log("restoring scheduled reminders");

    await NotificationHandler.cancelAllNotifications();

    for (Reminder reminder in await ReminderRepository.getAll()) {
      if (!reminder.enabled) {
        // Disabled alarms are simply not scheduled: cancelAll above has
        // already dropped any previously delivered notification.
        continue;
      }

      await sheduleReminder(reminder);
    }
  }
}

class _AppState extends State<App> {
  static int selectedId = 0;
  static final List<Widget> _pages = [
    const HomePage(),
    const SummaryPage(),
    // TODO: Fix this shit
    //const RemindersPage(),
    const MiscPage(),
  ];

  void change(int index) {
    setState(() {
      selectedId = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages.elementAt(selectedId),
      bottomNavigationBar: NavigationBar(onClick: change),
    );
  }
}
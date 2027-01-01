import 'package:material_ui/material_ui.dart' hide Notification;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:take_your_meds/common/notification_handler.dart';
import 'package:take_your_meds/common/reminder.dart';
import 'package:take_your_meds/common/reminder_scheduler.dart';
import 'package:take_your_meds/data/providers.dart';
import 'package:take_your_meds/data/repositories.dart';

import 'package:take_your_meds/widgets/reminder.dart' as reminder_page;
import 'package:take_your_meds/widgets/cancel_button.dart';
import 'package:take_your_meds/widgets/delete_button.dart';

class ReminderList extends ConsumerStatefulWidget {
  const ReminderList({super.key});

  @override
  ConsumerState<ReminderList> createState() => ReminderListState();
}

class ReminderListState extends ConsumerState<ReminderList> {
  /// Persists a toggle (or edit) coming from the reminder row, then re-syncs its
  /// notification: any previously scheduled alarm for this reminder is cancelled
  /// first so edits and disables take effect instead of stacking duplicates, and
  /// [ReminderScheduler.scheduleReminder] re-arms it (a no-op for disabled
  /// reminders). One-shot
  /// alarms that just expired are pushed to tomorrow's same time by the caller.
  /// The list itself refreshes through [remindersProvider].
  Future<void> replaceReminder(Reminder newVal) async {
    await ReminderRepository.update(newVal);

    // Drop this reminder's old alarms (Android persists them across restarts,
    // so without this a toggled-back-on reminder would fire twice).
    await NotificationHandler.cancelReminder(newVal.id ?? -1);
    await ReminderScheduler.scheduleReminder(newVal);
  }

  void switchSave(bool newVal, Reminder element) {
    if (!element.recurrent) {
      DateTime now = DateTime.now();
      DateTime time = element.time;
      DateTime updatedT = DateTime(
        now.year,
        now.month,
        now.day + 1,
        time.hour,
        time.minute,
        time.second,
      );

      replaceReminder(element.copyWith(enabled: newVal, time: updatedT));
    } else {
      replaceReminder(element.copyWith(enabled: newVal));
    }
  }

  Future<void> showReminder(Reminder element) async {
    var result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => reminder_page.Reminder(element)),
    );

    if (result == true) {
      deleteReminder(element);
    }

    if (result is Reminder) {
      // Update reminder
      await replaceReminder(result);
    }
  }

  Future<void> deleteReminder(Reminder element) async {
    bool? remove = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("del_reminder_title".tr()),
        content: Text("del_reminder".tr()),
        actions: const [CancelButton(), DeleteButton()],
      ),
    );

    if (remove == null) {
      return;
    }

    if (remove) {
      // Drop any pending alarms before removing the row, so a deleted
      // reminder never fires later (Android repeats persist across restarts).
      await NotificationHandler.cancelReminder(element.id ?? -1);

      await ReminderRepository.delete(element.id!);
    }
  }

  Widget _dayBadge(BuildContext context, String day) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        day.tr(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: colors.onSecondaryContainer,
        ),
      ),
    );
  }

  Widget _reminderTile(Reminder element) {
    bool isSwitched = element.enabled;
    bool recurrent = element.recurrent;

    DateTime reminderTime = element.time;
    bool isExpired = DateTime.now().isAfter(reminderTime);

    // If alarm is past now then disable
    if (!recurrent && isExpired) {
      isSwitched = false;
    }

    // Format in the app's locale, not the device's: easy_localization only
    // swaps the translation files, while DateFormat falls back to the
    // system locale — so a French device with the app forced to English
    // used to render "dimanche" instead of "Sunday".
    DateFormat dateFormat = DateFormat.Hm(context.locale.toString());
    if (!recurrent) {
      dateFormat.add_EEEE();
    }

    return Card(
      key: ValueKey<int?>(element.id),
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      child: ListTile(
        onTap: () => showReminder(element),
        onLongPress: () => deleteReminder(element),
        title: Text(dateFormat.format(reminderTime)),
        subtitle: recurrent
            ? Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: element.days
                      .map((day) => _dayBadge(context, day))
                      .toList(),
                ),
              )
            : null,
        trailing: Semantics(
          label: "toggle_reminder".tr(),
          child: Switch(
            value: isSwitched,
            onChanged: (value) => switchSave(value, element),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<Reminder>> asyncReminders = ref.watch(
      remindersProvider,
    );

    return asyncReminders.when(
      data: (List<Reminder> reminders) {
        if (reminders.isEmpty) {
          return Center(
            child: Text(
              "no_reminder".tr(),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: reminders.map(_reminderTile).toList(),
        );
      },
      error: (Object error, StackTrace stackTrace) =>
          Center(child: Text('$error')),
      loading: () => const Center(child: CircularProgressIndicator()),
    );
  }
}

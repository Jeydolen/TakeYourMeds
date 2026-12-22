import 'package:material_ui/material_ui.dart' hide Notification;

import 'package:easy_localization/easy_localization.dart';
import 'package:take_your_meds/app.dart';

import 'package:take_your_meds/common/notification_handler.dart';
import 'package:take_your_meds/common/reminder.dart';
import 'package:take_your_meds/data/repositories.dart';

import 'package:take_your_meds/widgets/reminder.dart' as reminder_page;
import 'package:take_your_meds/widgets/cancel_button.dart';

class ReminderList extends StatefulWidget {
  const ReminderList({super.key});

  @override
  State<StatefulWidget> createState() => ReminderListState();
}

class ReminderListState extends State<ReminderList> {
  List<Reminder>? reminders;

  @override
  void initState() {
    super.initState();
    fetchReminders();
  }

  Future<void> fetchReminders() async {
    List<Reminder> fetched = await ReminderRepository.getAll();

    if (mounted) {
      setState(() {
        reminders = fetched;
      });
    }
  }

  /// Persists a toggle (or edit) coming from the reminder row, then re-syncs its
  /// notification: any previously scheduled alarm for this reminder is cancelled
  /// first so edits and disables take effect instead of stacking duplicates, and
  /// [App.scheduleReminder] re-arms it (a no-op for disabled reminders). One-shot
  /// alarms that just expired are pushed to tomorrow's same time by the caller.
  Future<void> replaceReminder(Reminder newVal) async {
    int i = reminders!.indexWhere((reminder) => reminder.id == newVal.id);
    reminders![i] = newVal;

    await ReminderRepository.update(newVal);

    // Drop this reminder's old alarms (Android persists them across restarts,
    // so without this a toggled-back-on reminder would fire twice).
    await NotificationHandler.cancelReminder(newVal.id ?? -1);
    await App.scheduleReminder(newVal);
  }

  void switchSave(bool newVal, Reminder element) {
    setState(() {});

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

      // Tell ui to rebuild
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> deleteReminder(Reminder element) async {
    bool? remove = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("del_reminder_title").tr(),
        content: const Text("del_reminder").tr(),
        actions: [
          const CancelButton(),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("delete").tr(),
          ),
        ],
      ),
    );

    if (remove == null) {
      return;
    }

    if (remove) {
      // Drop any pending alarms before removing the row, so a deleted
      // reminder never fires later (Android repeats persist across restarts).
      await NotificationHandler.cancelReminder(element.id ?? -1);

      reminders!.remove(element);

      if (mounted) {
        setState(() {});
      }

      await ReminderRepository.delete(element.id!);
    }
  }

  List<Widget> generateElements(List<Reminder> json) {
    List<Widget> elements = [];
    elements.add(
      Center(
        child: const Text("reminders", style: TextStyle(fontSize: 25.0)).tr(),
      ),
    );

    for (Reminder el in json) {
      bool isSwitched = el.enabled;
      bool recurrent = el.recurrent;

      DateTime reminderTime = el.time;
      bool isExpired = DateTime.now().isAfter(reminderTime);

      // If alarm is past now then disable
      if (!recurrent && isExpired) {
        isSwitched = false;
      }

      List<Widget> dayBtns = [];
      if (recurrent) {
        for (String day in el.days) {
          ButtonStyle style = ButtonStyle(
            padding: const WidgetStatePropertyAll(EdgeInsets.zero),
            minimumSize: const WidgetStatePropertyAll(Size.zero),
            fixedSize: const WidgetStatePropertyAll(Size(20, 20)),
            shape: WidgetStateProperty.all(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18.0)),
            ),
          );

          Widget t = ElevatedButton(
            onPressed: () {},
            style: style,
            child: Text(day.tr()[0]),
          );
          dayBtns.add(t);
        }
      }

      Widget row = SizedBox(
        width: MediaQuery.of(context).size.width / 2,
        child: Wrap(children: dayBtns),
      );

      DateFormat dateFormat = DateFormat.Hm();
      if (!recurrent) {
        dateFormat.add_EEEE();
      }

      elements.add(
        ListTile(
          contentPadding: const EdgeInsets.fromLTRB(10, 0, 0, 0),
          key: UniqueKey(),
          title: TextButton(
            onPressed: () => showReminder(el),
            onLongPress: () => deleteReminder(el),
            child: Row(
              children: [
                SizedBox(
                  width: MediaQuery.of(context).size.width / 4,
                  child: Text(dateFormat.format(reminderTime)),
                ),
                row,
                Expanded(
                  child: Switch(
                    value: isSwitched,
                    onChanged: (t) => switchSave(t, el),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (elements.length == 1) {
      elements.add(Center(child: const Text("no_reminder").tr()));
    }

    return elements;
  }

  @override
  Widget build(BuildContext context) {
    if (reminders == null) {
      return const CircularProgressIndicator();
    }

    return ListView(children: generateElements(reminders!));
  }
}

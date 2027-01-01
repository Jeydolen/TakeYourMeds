import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/widgets/reminder_list.dart';

class RemindersPage extends StatelessWidget {
  const RemindersPage({super.key});

  Future<void> addReminder(BuildContext context) async {
    await Navigator.pushNamed(context, '/add_alarm');
  }

  @override
  Widget build(BuildContext context) {
    // The list itself watches remindersProvider: no manual reload is needed
    // when a reminder is added or edited on another page.
    return Scaffold(
      appBar: AppBar(title: Text("reminders".tr())),
      floatingActionButton: FloatingActionButton(
        heroTag: "reminders_add_alarm_fab",
        tooltip: "add_reminder".tr(),
        onPressed: () => addReminder(context),
        child: const Icon(Icons.add_alarm),
      ),
      body: const ReminderList(),
    );
  }
}

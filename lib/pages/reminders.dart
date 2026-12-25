import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/widgets/reminder_list.dart';

class RemindersPage extends StatefulWidget {
  const RemindersPage({super.key});

  @override
  State<StatefulWidget> createState() => RemindersPageState();
}

class RemindersPageState extends State<RemindersPage> {
  Key key = UniqueKey();

  void reloadPage() {
    setState(() {
      key = UniqueKey();
    });
  }

  void addReminder() async {
    var result = await Navigator.pushNamed(context, '/add_alarm');
    if (result != null) {
      reloadPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Alarms
    return Scaffold(
      key: key,
      appBar: AppBar(title: Text("reminders".tr())),
      floatingActionButton: FloatingActionButton(
        heroTag: "reminders_add_alarm_fab",
        tooltip: "add_reminder".tr(),
        onPressed: addReminder,
        child: const Icon(Icons.add_alarm),
      ),
      body: const ReminderList(),
    );
  }
}

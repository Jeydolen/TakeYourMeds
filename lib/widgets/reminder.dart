import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/utils.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/reminder.dart' as reminder_model;
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/time_button.dart';
import 'package:take_your_meds/widgets/delete_button.dart';

class Reminder extends StatefulWidget {
  const Reminder(this.reminder, {super.key});

  final reminder_model.Reminder reminder;

  @override
  State<StatefulWidget> createState() => ReminderState();
}

class ReminderState extends State<Reminder> {
  late reminder_model.Reminder reminder;
  late DateTime reminderTime;
  late bool recurrent;
  DateTime? time;
  Widget? dropdown;
  String currMed = "none";
  List<Medication>? medList;

  Map<String, bool> days = {
    "mon": true,
    "tue": false,
    "wed": false,
    "thu": false,
    "fri": false,
    "sat": false,
    "sun": false,
  };

  @override
  void initState() {
    super.initState();

    reminder = widget.reminder;
    reminderTime = reminder.time;
    recurrent = reminder.recurrent;

    if (reminder.medUid != null) {
      currMed = reminder.medUid!;
    }

    // Hydrate the editable day set from the stored list.
    for (String key in days.keys) {
      days[key] = reminder.days.contains(key);
    }

    generateDropDown();
  }

  /// Rebuilds the edited reminder as a brand-new [Reminder] (the model is
  /// immutable), keeping its primary key so the repository can target the
  /// right row. "none" medication maps back to `null`.
  reminder_model.Reminder buildUpdated() {
    DateTime reminderTime = time ??= this.reminderTime;

    return reminder_model.Reminder(
      id: reminder.id,
      enabled: reminder.enabled,
      recurrent: recurrent,
      time: reminderTime,
      days: recurrent
          ? days.entries.where((entry) => entry.value).map((e) => e.key).toList()
          : const <String>[],
      medUid: currMed != "none" ? currMed : null,
    );
  }

  void saveData() {
    ReminderRepository.update(buildUpdated());
  }

  void switchDay(String dayKey) {
    setState(() {
      recurrent = true;
      days[dayKey] = !days[dayKey]!;
    });
  }

  void changeMed(String medUid) {
    setState(() {
      currMed = medUid;
    });
  }

  Future<void> generateDropDown() async {
    List<Medication> medications = await MedRepository.getAll();

    if (!mounted) {
      return;
    }

    setState(() {
      medList = medications;
    });

    List<DropdownMenuItem<String>> dropDownMeds =
        generateDropdownItems(medications);

    // Adding default value
    dropDownMeds.add(
      DropdownMenuItem<String>(value: 'none', child: const Text("none").tr()),
    );

    setState(() {
      dropdown = DropdownButtonFormField<String>(
        initialValue: currMed,
        onChanged: (value) => changeMed(value!),
        items: dropDownMeds,
      );
    });
  }

  Widget showReminder() {
    List<Widget> dayButtons = [];
    if (recurrent) {
      for (MapEntry<String, bool> entry in days.entries) {
        String day = entry.key;
        bool enabled = entry.value;

        ButtonStyle style = ButtonStyle(
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(18.0)),
          ),
        );

        Widget t = enabled
            ? ElevatedButton(
                onPressed: () => switchDay(day),
                style: style,
                child: Text(day.tr()),
              )
            : TextButton(
                onPressed: () => switchDay(day),
                style: style,
                child: Text(day.tr()),
              );
        dayButtons.add(t);
      }
    }

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.of(context).size.width * .1,
      ),
      child: SizedBox(
        width: MediaQuery.of(context).size.width * .9,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            Text("${tr("medication").capitalize()} :"),
            dropdown ??= const CircularProgressIndicator(),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TimeButton(
                  onPressed: (DateTime newTime) {
                    setState(() {
                      time = DateTime(
                        reminderTime.year,
                        reminderTime.month,
                        reminderTime.day,
                        newTime.hour,
                        newTime.minute,
                      );

                      reminderTime = time!;
                    });
                  },
                  initialTime: reminderTime,
                ),
                ElevatedButton(
                  onPressed: () async {
                    DateTime? dt = await showDatePicker(
                      context: context,
                      initialDate: time ??= reminderTime,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2050),
                    );

                    if (dt != null) {
                      setState(() {
                        time = DateTime(
                          dt.year,
                          dt.month,
                          dt.day,
                          reminderTime.hour,
                          reminderTime.minute,
                        );

                        reminderTime = time!;
                      });
                    }
                  },
                  child: const Text("change_day").tr(),
                ),
              ],
            ),
            const SizedBox(height: 10),
            CheckboxListTile(
              title: const Text("recurrent").tr(),
              value: recurrent,
              onChanged: (value) {
                setState(() {
                  recurrent = !recurrent;
                });
              },
            ),
            const SizedBox(height: 10),
            Wrap(alignment: WrapAlignment.center, children: dayButtons),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const DeleteButton(),
                ElevatedButton(
                  onPressed: () {
                    saveData();
                    Navigator.pop(context, buildUpdated());
                  },
                  child: const Text("save").tr(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String medName = reminder.medUid ?? "none";
    if (medList != null && medName != "none") {
      medName = medList!.firstWhere((element) => element.uid == medName).name;
    }

    if (medName == "none") {
      medName = "medication".tr();
    }

    return Scaffold(
      appBar: AppBar(title: const Text("reminder_for").tr(args: [medName])),
      body: showReminder(),
    );
  }
}
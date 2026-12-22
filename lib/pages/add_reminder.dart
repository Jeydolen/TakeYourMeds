import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/app.dart';
import 'package:take_your_meds/common/enums/day.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/reminder.dart';
import 'package:take_your_meds/common/utils.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/time_button.dart';

class AddReminderPage extends StatefulWidget {
  const AddReminderPage({super.key});

  @override
  State<StatefulWidget> createState() => AddReminderPageState();
}

class AddReminderPageState extends State<AddReminderPage> {
  Widget dropdown = const CircularProgressIndicator();
  DateTime now = DateTime.now();
  String currMed = 'none';
  bool recurrent = false;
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

    // Load dropdown
    generateDropDown();
  }

  Future<void> saveData() async {
    final Reminder reminder = Reminder.fromSelection(
      enabled: true,
      recurrent: recurrent,
      time: now,
      selectedDays: days,
      medUid: currMed != 'none' ? currMed : null,
    );

    // Persist first so the reminder has a primary key, then schedule its
    // notification (a saved-but-unscheduled alarm used to silently never fire).
    final Reminder inserted = await ReminderRepository.insert(reminder);
    await App.scheduleReminder(inserted);

    if (mounted) {
      Navigator.pop(context, inserted);
    }
  }

  Widget dayBtn(Day day) {
    String key = day.string;
    ButtonStyle style = ButtonStyle(
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(18.0)),
      ),
    );

    if (!days[key]!) {
      return TextButton(
        onPressed: () {
          setState(() {
            days[key] = !days[key]!;
          });
        },
        style: style,
        child: Text(key.tr()),
      );
    }

    return ElevatedButton(
      onPressed: () {
        setState(() {
          days[key] = !days[key]!;
        });
      },
      style: style,
      child: Text(key.tr()),
    );
  }

  void changeMed(String? val) {
    setState(() {
      currMed = val!;
    });
  }

  Future<void> generateDropDown() async {
    List<Medication> medications = await MedRepository.getAll();

    List<DropdownMenuItem<String>> dropDownMeds =
        generateDropdownItems(medications);

    // Adding default value
    dropDownMeds.add(
      DropdownMenuItem<String>(value: 'none', child: const Text("none").tr()),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      dropdown = DropdownButtonFormField<String>(
        initialValue: currMed,
        onChanged: changeMed,
        items: dropDownMeds,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("add_reminder").tr()),
      body: Column(
        children: [
          TimeButton(
            onPressed: (DateTime newDate) {
              setState(() {
                now = newDate;
              });
            },
          ),
          CheckboxListTile(
            title: const Text("recurrent").tr(),
            value: recurrent,
            onChanged: (value) {
              setState(() {
                recurrent = !recurrent;
              });
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: dropdown,
          ),
          recurrent
              ? Wrap(
                alignment: WrapAlignment.center,
                children: Day.values.map((e) => dayBtn(e)).toList(),
              )
              : const SizedBox(),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: saveData, child: const Text("submit").tr()),
        ],
      ),
    );
  }
}
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/utils.dart';
import 'package:take_your_meds/common/database.dart';
import 'package:take_your_meds/common/enums/day.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/widgets/time_button.dart';

class AddReminderPage extends StatefulWidget {
  const AddReminderPage({super.key});

  @override
  State<StatefulWidget> createState() => AddReminderPageState();
}

class AddReminderPageState extends State<AddReminderPage> {
  Widget dropdown = const CircularProgressIndicator();
  DateTime now = DateTime.now();
  List<dynamic>? reminders;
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

    fetchReminders();
    // Load dropdown
    generateDropDown();
  }

  Future<void> saveData() async {
    final Map<String, dynamic> obj = AddReminderPageState.buildReminderRow(
      recurrent: recurrent,
      time: now,
      selectedDays: days,
      medUid: currMed != 'none' ? currMed : null,
    );

    await DatabaseHandler().insert("reminders", obj);

    if (mounted) {
      Navigator.pop(context, obj);
    }
  }

  /// Builds the row inserted into the `reminders` table from the current
  /// selection. Kept as a pure static mapping so it can be unit-tested:
  /// SQLite stores booleans as INTEGER, and the `days` column is TEXT
  /// holding a JSON list of day keys ("mon", "tue", ...). Non-recurrent
  /// reminders get NULL there — never the string "null".
  static Map<String, dynamic> buildReminderRow({
    required bool recurrent,
    required DateTime time,
    required Map<String, bool> selectedDays,
    String? medUid,
  }) {
    final List<String> activeDays = selectedDays.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();

    return {
      "enabled": 1,
      "recurrent": recurrent ? 1 : 0,
      "time": time.toIso8601String(),
      "days": recurrent && activeDays.isNotEmpty ? jsonEncode(activeDays) : null,
      // Omitted entirely when [medUid] is null (non-recurrent reminders).
      "med_uid": ?medUid,
    };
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

  void changeMed(dynamic val) {
    setState(() {
      currMed = val;
    });
  }

  void generateDropDown() async {
    List<dynamic> meds = await Utils.fetchMeds();

    List<Medication> medications = [];
    for (var element in meds) {
      medications.add(
        Medication(
          element["name"],
          element["dose"],
          element["unit"],
          element["notes"],
          element["uid"],
        ),
      );
    }

    List<DropdownMenuItem> dropDownMeds = generateDropdownItems(medications);

    // Adding default value
    dropDownMeds.add(
      DropdownMenuItem<String>(value: 'none', child: const Text("none").tr()),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      dropdown = DropdownButtonFormField<dynamic>(
        initialValue: currMed,
        onChanged: changeMed,
        items: dropDownMeds,
      );
    });
  }

  Future<void> fetchReminders() async {
    List<dynamic> fetched = await Utils.fetchReminders();
    if (!mounted) {
      return;
    }
    setState(() {
      reminders = fetched;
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

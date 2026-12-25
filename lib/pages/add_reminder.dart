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
  Widget dropdown = const Center(child: CircularProgressIndicator());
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

  Widget dayChip(Day day) {
    final String key = day.string;
    return FilterChip(
      label: Text(key.tr()),
      selected: days[key]!,
      onSelected: (bool selected) {
        setState(() {
          days[key] = selected;
        });
      },
    );
  }

  void changeMed(String? val) {
    setState(() {
      currMed = val!;
    });
  }

  Future<void> generateDropDown() async {
    List<Medication> medications = await MedRepository.getAll();

    List<DropdownMenuItem<String>> dropDownMeds = generateDropdownItems(
      medications,
    );

    // Adding default value
    dropDownMeds.add(
      DropdownMenuItem<String>(value: 'none', child: Text("none".tr())),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      dropdown = DropdownButtonFormField<String>(
        isExpanded: true,
        decoration: InputDecoration(labelText: "medication".tr().capitalize()),
        initialValue: currMed,
        onChanged: changeMed,
        items: dropDownMeds,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("add_reminder".tr())),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TimeButton(
              onPressed: (DateTime newDate) {
                setState(() {
                  now = newDate;
                });
              },
            ),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text("recurrent".tr()),
            value: recurrent,
            onChanged: (value) {
              setState(() {
                recurrent = !recurrent;
              });
            },
          ),
          const SizedBox(height: 8),
          dropdown,
          if (recurrent) ...[
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: Day.values.map(dayChip).toList(),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: saveData,
            icon: const Icon(Icons.check),
            label: Text("submit".tr()),
          ),
        ],
      ),
    );
  }
}

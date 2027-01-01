import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:take_your_meds/common/utils.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/reminder.dart' as reminder_model;
import 'package:take_your_meds/data/providers.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/time_button.dart';
import 'package:take_your_meds/widgets/delete_button.dart';

class Reminder extends ConsumerStatefulWidget {
  const Reminder(this.reminder, {super.key});

  final reminder_model.Reminder reminder;

  @override
  ConsumerState<Reminder> createState() => ReminderState();
}

class ReminderState extends ConsumerState<Reminder> {
  late reminder_model.Reminder reminder;
  late DateTime reminderTime;
  late bool recurrent;
  DateTime? time;
  String currMed = "none";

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
          ? days.entries
                .where((entry) => entry.value)
                .map((e) => e.key)
                .toList()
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

  Widget _medicationDropdown(List<Medication> medications) {
    final List<DropdownMenuItem<String>> dropDownMeds = generateDropdownItems(
      medications,
    );

    // Adding default value
    dropDownMeds.add(
      DropdownMenuItem<String>(value: 'none', child: Text("none".tr())),
    );

    // The medication this reminder was attached to may have been deleted
    // since (soft-deleted meds are hidden from getAll): DropdownButton
    // crashes when its value matches no item, so fall back to "none"
    // instead of taking the whole edit page down.
    if (currMed != "none" &&
        !dropDownMeds.any((item) => item.value == currMed)) {
      currMed = "none";
    }

    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: currMed,
      onChanged: (value) => changeMed(value!),
      items: dropDownMeds,
    );
  }

  Widget _dayChip(String day) {
    return FilterChip(
      label: Text(day.tr()),
      selected: days[day]!,
      onSelected: (_) => switchDay(day),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<Medication>> asyncMeds = ref.watch(medsProvider);
    final List<Medication>? medList = asyncMeds.value;

    String medName = reminder.medUid ?? "none";
    if (medList != null && medName != "none") {
      // The attached medication may have been deleted since: look it up
      // without firstWhere's StateError and degrade to "none".
      final Iterable<Medication> matches = medList.where(
        (element) => element.uid == medName,
      );
      medName = matches.isEmpty ? "none" : matches.first.name;
    }

    if (medName == "none") {
      medName = "medication".tr();
    }

    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text("reminder_for".tr(args: [medName]))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Text(
            "${tr("medication").capitalize()} :",
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          asyncMeds.when(
            data: (List<Medication> medications) =>
                _medicationDropdown(medications),
            error: (Object error, StackTrace stackTrace) => Text('$error'),
            loading: () => const Center(child: CircularProgressIndicator()),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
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
              OutlinedButton.icon(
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
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text("change_day".tr()),
              ),
            ],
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
          if (recurrent) ...[
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: days.keys.map(_dayChip).toList(),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const DeleteButton(),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () {
                  saveData();
                  Navigator.pop(context, buildUpdated());
                },
                icon: const Icon(Icons.save_outlined),
                label: Text("save".tr()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

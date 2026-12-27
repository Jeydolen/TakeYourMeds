import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/time_button.dart';

class TookMedPresentationPage extends StatefulWidget {
  const TookMedPresentationPage({super.key});

  @override
  State<StatefulWidget> createState() => TookMedPresentationPageState();
}

class TookMedPresentationPageState extends State<TookMedPresentationPage> {
  late Medication med;
  DateTime now = DateTime.now();
  TextEditingController quantityField = TextEditingController(text: "1");
  TextEditingController reasonField = TextEditingController(text: "/");
  bool _validate = false;

  Future<void> saveData() async {
    if (quantityField.text.isEmpty) {
      setState(() {
        _validate = true;
      });
      return;
    }

    final MedEvent event = MedEvent(
      med,
      int.parse(quantityField.text),
      now,
      reasonField.text,
    );

    await EventRepository.insert(event);

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    med = ModalRoute.of(context)!.settings.arguments as Medication;
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;

    return Scaffold(
      appBar: AppBar(title: Text("took_med".tr(args: [med.name]))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Text("med_name".tr(args: [med.name]), style: textTheme.bodyLarge),
          const SizedBox(height: 16),
          Text(
            "med_dosage".tr(args: [med.formattedDose, tr(med.unit.string)]),
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Text(
            "med_notes".tr(args: [(med.notes.isEmpty) ? "/" : med.notes]),
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TimeButton(
                // Passing the current datetime keeps the day selected via
                // "change day" in sync with the time button: otherwise the
                // widget would rebuild the picked time on *today's* date and
                // reset the day the user chose.
                initialTime: now,
                onPressed: (DateTime newDate) {
                  setState(() {
                    now = newDate;
                  });
                },
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  DateTime? dt = await showDatePicker(
                    context: context,
                    initialDate: now,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2050),
                  );

                  if (dt != null) {
                    setState(() {
                      now = DateTime(
                        dt.year,
                        dt.month,
                        dt.day,
                        now.hour,
                        now.minute,
                      );
                    });
                  }
                },
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text("change_day".tr()),
              ),
            ],
          ),
          const SizedBox(height: 24),
          TextField(
            decoration: InputDecoration(
              label: Text("quantity".tr()),
              errorText: _validate ? "no_empty_value".tr() : null,
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            controller: quantityField,
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: InputDecoration(label: Text("reason".tr())),
            keyboardType: TextInputType.text,
            controller: reasonField,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: saveData,
            icon: const Icon(Icons.check),
            label: Text("add_summary".tr()),
          ),
        ],
      ),
    );
  }
}

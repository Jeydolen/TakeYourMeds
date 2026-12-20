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
    return Scaffold(
        appBar: AppBar(title: const Text("took_med").tr(args: [med.name])),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ListView(
            children: [
              const SizedBox(height: 20),
              const Text("med_name").tr(args: [med.name]),
              const SizedBox(height: 20),
              const Text("med_dosage").tr(args: [
                med.dose.toString(),
                tr(med.unit.string),
              ]),
              const SizedBox(height: 20),
              const Text("med_notes").tr(args: [
                (med.notes.isEmpty) ? "/" : med.notes,
              ]),
              const SizedBox(height: 20),
              Row(
                children: [
                  TimeButton(
                    onPressed: (DateTime newDate) {
                      setState(() {
                        now = newDate;
                      });
                    },
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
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
                    child: const Text("change_day").tr(),
                  ),
                ],
              ),
              SizedBox(
                width: 50,
                child: TextField(
                  decoration: InputDecoration(
                    label: const Text("quantity").tr(),
                    errorText: _validate ? "no_empty_value".tr() : null,
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  controller: quantityField,
                ),
              ),
              SizedBox(
                width: 50,
                child: TextField(
                  decoration: InputDecoration(label: const Text("reason").tr()),
                  keyboardType: TextInputType.text,
                  controller: reasonField,
                ),
              ),
              ElevatedButton(
                onPressed: saveData,
                child: const Text("add_summary").tr(),
              ),
            ],
          ),
        ));
  }
}
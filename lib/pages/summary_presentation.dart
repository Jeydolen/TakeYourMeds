import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/utils.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/data/repositories.dart';

class SummaryPresentationPage extends StatefulWidget {
  const SummaryPresentationPage({super.key, required this.event});
  final MedEvent event;

  @override
  State<StatefulWidget> createState() => SummaryPresentationPageState();
}

class SummaryPresentationPageState extends State<SummaryPresentationPage> {
  late MedEvent event;
  bool edit = false;
  List<Medication>? meds;
  Widget dropDown = const CircularProgressIndicator();

  void editEvent(String? uid) async {
    if (uid != null && uid != event.uid) {
      setState(() {
        Medication med = meds!.firstWhere((element) => element.uid == uid);
        event = event.copyWithMedication(med);
      });
    }
  }

  Future<void> generateDropDown() async {
    meds ??= await MedRepository.getAll();

    List<DropdownMenuItem<String>> a = generateDropdownItems(meds ?? []);
    if (!mounted) {
      return;
    }
    setState(() {
      dropDown = (a.length == 1)
          ? const Text("one_med_length").tr()
          : DropdownButtonFormField<String>(
              initialValue: event.uid,
              onChanged: (value) => editEvent(value),
              items: a,
            );
    });
  }

  void save() {
    Navigator.pop(context, event);
  }

  @override
  void initState() {
    super.initState();
    event = widget.event;
    generateDropDown();
  }

  @override
  Widget build(BuildContext context) {
    Icon editIcon = edit ? const Icon(Icons.cancel) : const Icon(Icons.edit);

    final String? rVal = event.reason;
    final Medication eventMed = event.medication;

    return Scaffold(
        appBar: AppBar(
          actions: [
            ElevatedButton(
              onPressed: () => setState(() {
                edit = !edit;
              }),
              child: editIcon,
            )
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: ListView(
            children: [
              const SizedBox(height: 20),
              edit
                  ? dropDown
                  : const Text("med_name").tr(args: [eventMed.name]),
              const SizedBox(height: 20),
              const Text("med_dosage_unit").tr(
                args: [
                  event.quantity.toString(),
                  eventMed.dose.toString(),
                  eventMed.unit.string,
                ],
              ),
              const SizedBox(height: 20),
              const Text("med_notes")
                  .tr(args: [(eventMed.notes.isEmpty) ? "/" : eventMed.notes]),
              const SizedBox(height: 20),
              const Text("time").tr(args: [event.time]),
              const SizedBox(height: 20),
              const Text("med_reason").tr(args: [
                (rVal == null || rVal.isEmpty) ? "/" : rVal,
              ]),
              const SizedBox(height: 20),
              edit
                  ? ElevatedButton(
                      onPressed: save,
                      child: const Text("save").tr(),
                    )
                  : const SizedBox(),
            ],
          ),
        ));
  }
}
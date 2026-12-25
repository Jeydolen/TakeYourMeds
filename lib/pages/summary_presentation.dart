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
  Widget dropDown = const Center(child: CircularProgressIndicator());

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
          ? Text("one_med_length".tr())
          : DropdownButtonFormField<String>(
              initialValue: event.uid,
              isExpanded: true,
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
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;
    final Icon editIcon = edit
        ? const Icon(Icons.close)
        : const Icon(Icons.edit_outlined);

    final String? rVal = event.reason;
    final Medication eventMed = event.medication;

    return Scaffold(
      appBar: AppBar(
        title: Text("summary".tr()),
        actions: [
          IconButton(
            tooltip: (edit ? "cancel" : "edit").tr(),
            onPressed: () => setState(() {
              edit = !edit;
            }),
            icon: editIcon,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          if (edit)
            dropDown
          else
            Text(
              "med_name".tr(args: [eventMed.name]),
              style: textTheme.bodyLarge,
            ),
          const SizedBox(height: 16),
          Text(
            "med_dosage_unit".tr(
              args: [
                event.quantity.toString(),
                eventMed.dose.toString(),
                eventMed.unit.string,
              ],
            ),
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Text(
            "med_notes".tr(
              args: [(eventMed.notes.isEmpty) ? "/" : eventMed.notes],
            ),
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Text("time".tr(args: [event.time]), style: textTheme.bodyLarge),
          const SizedBox(height: 16),
          Text(
            "med_reason".tr(
              args: [(rVal == null || rVal.isEmpty) ? "/" : rVal],
            ),
            style: textTheme.bodyLarge,
          ),
          if (edit) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: save,
              icon: const Icon(Icons.save_outlined),
              label: Text("save".tr()),
            ),
          ],
        ],
      ),
    );
  }
}

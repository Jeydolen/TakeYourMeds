import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/data/repositories.dart';

class Alarm extends StatefulWidget {
  const Alarm({super.key, this.payload});

  final dynamic payload;

  @override
  State<StatefulWidget> createState() => AlarmState();
}

class AlarmState extends State<Alarm> {
  final TextEditingController reasonField =
      TextEditingController(text: "reminder".tr());
  final TextEditingController quantityField = TextEditingController(text: "1");
  Medication? med;
  bool _validateNumber = false;

  void leavePage() {
    Navigator.pop(context);
  }

  @override
  void initState() {
    super.initState();

    if (widget.payload != null) {
      getMedFromUid(widget.payload as String);
    }
  }

  @override
  void dispose() {
    reasonField.dispose();
    quantityField.dispose();
    super.dispose();
  }

  Future<void> saveData() async {
    final int? quantity = int.tryParse(quantityField.text.trim());

    if (quantity == null) {
      setState(() {
        _validateNumber = true;
      });
      return;
    }

    if (med == null) {
      // No medication loaded yet: nothing to record.
      return;
    }

    final MedEvent event = MedEvent(med!, quantity, DateTime.now(), reasonField.text);
    await EventRepository.insert(event);

    if (mounted) {
      // Known bug: When Navigator.pop() is called main page is not updated
      // TODO: Fix
      leavePage();
    }
  }

  Future<void> getMedFromUid(String uid) async {
    Medication? fetched;
    try {
      fetched = await MedRepository.byUid(uid);
    } catch (_) {
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      med = fetched;
    });
  }

  @override
  Widget build(BuildContext context) {
    String title = "med_reminder".tr();
    List<Widget> rows = [
      const SizedBox(height: 20),
      const Text(
        "reminder_take",
        style: TextStyle(fontSize: 20),
      ).tr(args: ["medication".tr()]),
      const SizedBox(height: 20),
      ElevatedButton(
        onPressed: leavePage,
        child: const Text("i_understand").tr(),
      ),
    ];

    if (med != null) {
      title = med!.name;
      rows = [
        const SizedBox(height: 20),
        const Text("med_name").tr(args: [med!.name]),
        const SizedBox(height: 20),
        const Text("med_dosage").tr(args: [
          "${med!.dose}",
          tr(med!.unit.string),
        ]),
        const SizedBox(height: 20),
        const Text("med_notes").tr(args: [
          (med!.notes.isEmpty) ? "/" : med!.notes
        ]),
        const SizedBox(height: 20),
        SizedBox(
          width: MediaQuery.of(context).size.width * .8,
          child: TextField(
            decoration: InputDecoration(
              label: const Text("quantity").tr(),
              errorText: _validateNumber ? "no_empty_value".tr() : null,
            ),
            keyboardType: TextInputType.number,
            controller: quantityField,
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: MediaQuery.of(context).size.width * .8,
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
      ];
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.of(context).size.width * .2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: rows,
        ),
      ),
    );
  }
}
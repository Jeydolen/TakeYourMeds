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
  final TextEditingController reasonField = TextEditingController(
    text: "reminder".tr(),
  );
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

    // Not a number, or negative: the event would be invalid (MedEvent
    // asserts a non-negative quantity), so refuse and flag the field.
    if (quantity == null || quantity < 0) {
      setState(() {
        _validateNumber = true;
      });
      return;
    }

    if (med == null) {
      // No medication loaded yet: nothing to record.
      return;
    }

    final MedEvent event = MedEvent(
      med!,
      quantity,
      DateTime.now(),
      reasonField.text,
    );
    await EventRepository.insert(event);

    if (mounted) {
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
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;
    String title = "med_reminder".tr();
    List<Widget> rows = [
      const SizedBox(height: 8),
      Text(
        "reminder_take".tr(args: ["medication".tr()]),
        style: textTheme.titleMedium,
      ),
      const SizedBox(height: 24),
      FilledButton(onPressed: leavePage, child: Text("i_understand".tr())),
    ];

    if (med != null) {
      title = med!.name;
      rows = [
        const SizedBox(height: 8),
        Text("med_name".tr(args: [med!.name]), style: textTheme.bodyLarge),
        const SizedBox(height: 12),
        Text(
          "med_dosage".tr(args: [med!.formattedDose, tr(med!.unit.string)]),
          style: textTheme.bodyLarge,
        ),
        const SizedBox(height: 12),
        Text(
          "med_notes".tr(args: [(med!.notes.isEmpty) ? "/" : med!.notes]),
          style: textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        TextField(
          decoration: InputDecoration(
            label: Text("quantity".tr()),
            errorText: _validateNumber ? "no_empty_value".tr() : null,
          ),
          keyboardType: TextInputType.number,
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
      ];
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: rows,
      ),
    );
  }
}

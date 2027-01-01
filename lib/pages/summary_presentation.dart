import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:take_your_meds/common/utils.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/data/providers.dart';

class SummaryPresentationPage extends ConsumerStatefulWidget {
  const SummaryPresentationPage({super.key, required this.event});
  final MedEvent event;

  @override
  ConsumerState<SummaryPresentationPage> createState() =>
      SummaryPresentationPageState();
}

class SummaryPresentationPageState
    extends ConsumerState<SummaryPresentationPage> {
  late MedEvent event;
  bool edit = false;

  void editEvent(String? uid) {
    if (uid != null && uid != event.uid) {
      final List<Medication> meds =
          ref.read(medsProvider).value ?? const <Medication>[];
      setState(() {
        Medication med = meds.firstWhere((element) => element.uid == uid);
        event = event.copyWithMedication(med);
      });
    }
  }

  Widget _buildDropDown(AsyncValue<List<Medication>> asyncMeds) {
    if (asyncMeds.isLoading && !asyncMeds.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    if (asyncMeds.hasError && !asyncMeds.hasValue) {
      return Center(child: Text('${asyncMeds.error}'));
    }

    final List<Medication> meds = asyncMeds.value ?? const <Medication>[];
    if (meds.length == 1) {
      return Text("one_med_length".tr());
    }

    final List<DropdownMenuItem<String>> items = generateDropdownItems(meds);
    if (!items.any((item) => item.value == event.uid)) {
      // Events keep their history when a medication is soft-deleted: keep the
      // current medication selectable so the dropdown always matches the event.
      items.insert(
        0,
        generateDropdownItems(<Medication>[event.medication]).first,
      );
    }

    return DropdownButtonFormField<String>(
      initialValue: event.uid,
      isExpanded: true,
      onChanged: (value) => editEvent(value),
      items: items,
    );
  }

  void save() {
    Navigator.pop(context, event);
  }

  @override
  void initState() {
    super.initState();
    event = widget.event;
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<Medication>> asyncMeds = ref.watch(medsProvider);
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
            _buildDropDown(asyncMeds)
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
                eventMed.formattedDose,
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

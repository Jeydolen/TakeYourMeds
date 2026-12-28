import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/common/data_importer.dart';
import 'package:take_your_meds/widgets/cancel_button.dart';

/// Intermediate step of the import flow: lets the user pick which elements
/// of the parsed file to merge. Everything (medications, events, moods,
/// reminders) is selected by default; the dialog pops an [ImportSelection],
/// or `null` when the user cancels.
class ImportSelectionDialog extends StatefulWidget {
  const ImportSelectionDialog({super.key, required this.data});

  /// Parsed content of the file (see [DataImporter.parse]).
  final ParsedData data;

  @override
  State<ImportSelectionDialog> createState() => _ImportSelectionDialogState();
}

class _ImportSelectionDialogState extends State<ImportSelectionDialog> {
  late Set<String> _selectedUids = widget.data.meds
      .map((med) => med.uid)
      .toSet();
  bool _events = true;
  bool _moods = true;
  bool _reminders = true;

  void _toggleAll(bool selected) {
    setState(() {
      _selectedUids = selected
          ? widget.data.meds.map((med) => med.uid).toSet()
          : <String>{};
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text("import_selection_title".tr()),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "import_counts".tr(
                args: [
                  widget.data.meds.length.toString(),
                  widget.data.events.length.toString(),
                  widget.data.moods.length.toString(),
                  widget.data.reminders.length.toString(),
                ],
              ),
            ),
            if (widget.data.skipped > 0)
              Text(
                "import_skipped".tr(args: [widget.data.skipped.toString()]),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            // The merge rewrites the editable fields of medications that
            // already exist in the app (matched on uid) — say so upfront.
            Text(
              "import_upsert_warning".tr(),
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
            Text("import_selection_hint".tr()),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed: () => _toggleAll(true),
                  child: Text("import_select_all".tr()),
                ),
                TextButton(
                  onPressed: () => _toggleAll(false),
                  child: Text("import_select_none".tr()),
                ),
              ],
            ),
            for (final med in widget.data.meds)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  "${med.name} ${med.formattedDose} ${med.unit.string.tr()}",
                ),
                value: _selectedUids.contains(med.uid),
                onChanged: (bool? value) {
                  setState(() {
                    if (value ?? false) {
                      _selectedUids.add(med.uid);
                    } else {
                      _selectedUids.remove(med.uid);
                    }
                  });
                },
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text("import_events".tr()),
              value: _events,
              onChanged: (bool value) {
                setState(() => _events = value);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text("import_moods".tr()),
              value: _moods,
              onChanged: (bool value) {
                setState(() => _moods = value);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text("import_reminders".tr()),
              value: _reminders,
              onChanged: (bool value) {
                setState(() => _reminders = value);
              },
            ),
          ],
        ),
      ),
      actions: [
        const CancelButton(),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop(
              ImportSelection(
                medUids: Set<String>.of(_selectedUids),
                events: _events,
                moods: _moods,
                reminders: _reminders,
              ),
            );
          },
          child: Text("import".tr()),
        ),
      ],
    );
  }
}

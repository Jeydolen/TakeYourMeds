import 'dart:convert';
import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/common/export_service.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/mood_event.dart';
import 'package:take_your_meds/common/reminder.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/export_feedback.dart';

class ImportExportWidget extends StatefulWidget {
  const ImportExportWidget({super.key});

  @override
  State<StatefulWidget> createState() => ImportExportWidgetState();
}

class ImportExportWidgetState extends State<ImportExportWidget> {
  bool _exporting = false;

  Future<void> export() async {
    if (_exporting) {
      return;
    }
    setState(() => _exporting = true);
    try {
      // Domain objects are serialized through their toJson(), which keeps the
      // exported shape close to the previous raw-row dump (see Medication and
      // MedEvent/MoodEvent models). NOTE: events now carry the nested
      // medication fields under "uid" rather than the old flat column names.
      final List<Medication> meds = await MedRepository.getAll();
      final List<MoodEvent> moods = await MoodRepository.getAll();
      final List<Reminder> reminders = await ReminderRepository.getAll();

      final Map<String, dynamic> allData = {
        "meds": meds.map((med) => med.toJson()).toList(),
        "events": (await EventRepository.getAllWithMedication())
            .map((event) => event.toJson())
            .toList(),
        "moods": moods.map((mood) => mood.toJson()).toList(),
        "reminders": reminders.map((reminder) => reminder.toJson()).toList(),
      };

      final Uint8List bytes = Uint8List.fromList(
        utf8.encode(jsonEncode(allData)),
      );
      final ExportResult result = await ExportService.exportBytes(
        fileName: "take_your_meds_data.json",
        bytes: bytes,
        mimeType: "application/json",
        dialogTitle: "select_path".tr(),
        allowedExtensions: const ["json"],
      );
      if (mounted) {
        showExportResultSnackBar(context, result);
      }
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  void import() async {
    // Legacy JSON import (data files from v1.x of the app). Not implemented
    // yet; see git history for the previous draft.
    // TODO: Implement import of exported data files.
    return;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          //TextButton(onPressed: import, child: const Text("import").tr()),
          TextButton(
            onPressed: _exporting ? null : export,
            child: Text("export_data".tr()),
          ),
        ],
      ),
    );
  }
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/app.dart';
import 'package:take_your_meds/common/data_importer.dart';
import 'package:take_your_meds/common/export_service.dart';
import 'package:take_your_meds/common/import_service.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/mood_event.dart';
import 'package:take_your_meds/common/reminder.dart';
import 'package:take_your_meds/data/app_database.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/export_feedback.dart';
import 'package:take_your_meds/widgets/import_selection_dialog.dart';
import 'package:take_your_meds/pages/misc.dart';

class ImportExportWidget extends StatefulWidget {
  const ImportExportWidget({super.key});

  @override
  State<StatefulWidget> createState() => ImportExportWidgetState();
}

class ImportExportWidgetState extends State<ImportExportWidget> {
  bool _exporting = false;
  bool _importing = false;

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

  /// Full import flow: pick a JSON file, parse it (v3 domain-object or
  /// v2.1.0 raw-row export, auto-detected), let the user select what to
  /// merge, then merge into the database. Skipped entries are reported in
  /// the final snackbar.
  void import() async {
    if (_importing) {
      return;
    }
    setState(() => _importing = true);
    try {
      final ImportResult result = await ImportService.pickAndReadJson(
        dialogTitle: "select_path".tr(),
      );

      switch (result.outcome) {
        case ImportOutcome.canceled:
          if (mounted) {
            _showImportSnackBar(context, "aborted");
          }
          return;
        case ImportOutcome.invalidFormat:
          if (mounted) {
            _showImportSnackBar(context, "invalid_format");
          }
          return;
        case ImportOutcome.failed:
          if (mounted) {
            _showImportSnackBar(context, "import_failed");
          }
          return;
        case ImportOutcome.loaded:
          break;
      }

      final ParsedData parsed;
      try {
        parsed = DataImporter.parse(result.data);
      } on ImportFormatException catch (_) {
        if (mounted) {
          _showImportSnackBar(context, "invalid_format");
        }
        return;
      }

      if (parsed.meds.isEmpty &&
          parsed.events.isEmpty &&
          parsed.moods.isEmpty &&
          parsed.reminders.isEmpty) {
        if (mounted) {
          _showImportSnackBar(context, "import_no_data");
        }
        return;
      }

      if (!mounted) {
        return;
      }
      final ImportSelection? selection = await showDialog<ImportSelection>(
        context: context,
        builder: (_) => ImportSelectionDialog(data: parsed),
      );
      if (selection == null) {
        if (mounted) {
          _showImportSnackBar(context, "aborted");
        }
        return;
      }

      final ImportSummary summary;
      try {
        summary = await DataImporter.merge(
          parsed,
          selection,
          appDatabase,
        );
      } catch (_) {
        // A failed transaction (locked or corrupt database, ...) must not
        // crash the app: the merge runs in a single transaction, so the
        // database is left untouched and the user is simply told the
        // import could not be applied.
        if (mounted) {
          _showImportSnackBar(context, "import_merge_failed");
        }
        return;
      }

      // Reminders may reference imported meds: re-arm the alarm scheduler
      // and refresh the misc page lists.
      await App.restoreScheduledReminders();
      if (!mounted) {
        return;
      }
      MiscPage.reloadPage(context);

      if (summary.isEmpty && summary.skipped == 0) {
        _showImportSnackBar(context, "import_no_data");
      } else {
        _showImportSnackBar(
          context,
          "import_report",
          args: [
            summary.meds,
            summary.events,
            summary.moods,
            summary.reminders,
            summary.skipped,
          ],
        );
      }
    } finally {
      if (mounted) {
        setState(() => _importing = false);
      }
    }
  }

  void _showImportSnackBar(BuildContext context, String key,
      {List<Object>? args}) {
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            key.tr(args: args?.map((Object a) => a.toString()).toList()),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextButton(
            onPressed: _importing ? null : import,
            child: Text("import".tr()),
          ),
          TextButton(
            onPressed: _exporting ? null : export,
            child: Text("export_data".tr()),
          ),
        ],
      ),
    );
  }
}

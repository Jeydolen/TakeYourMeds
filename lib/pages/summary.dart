import 'dart:convert';
import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/common/export_service.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/mood_event.dart';
import 'package:take_your_meds/common/enums/supported_formats.dart';
import 'package:take_your_meds/data/repositories.dart';

import 'package:take_your_meds/pages/graphs.dart';

import 'package:take_your_meds/widgets/export_dialog.dart';
import 'package:take_your_meds/widgets/export_feedback.dart';
import 'package:take_your_meds/widgets/summary_calendar.dart';

class SummaryPage extends ConsumerStatefulWidget {
  const SummaryPage({super.key});

  @override
  ConsumerState<SummaryPage> createState() => SummaryPageState();
}

class SummaryPageState extends ConsumerState<SummaryPage> {
  bool addMoods = true;

  void showGraph() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GraphsPage()),
    );
  }

  String buildCSV(List<MedEvent> eventList, List<MoodEvent> moods) {
    // Exports medication data
    String data = "";
    final List<String> medHeaderRow = [
      for (final String header in MedEvent.header)
        toBeginningOfSentenceCase(header)!,
    ];
    data += "${medHeaderRow.join(",")}\n";

    for (MedEvent event in eventList) {
      data += event.toCSV();
    }
    // ----------------------------

    data += "\n\n";
    // Exports mood data
    final List<String> moodHeaderRow = [
      for (final String header in MoodEvent.headers)
        toBeginningOfSentenceCase(header)!,
    ];
    data += "${moodHeaderRow.join(",")}\n";

    for (MoodEvent mood in moods) {
      data += mood.toCSV();
    }
    return data;
  }

  Future<void> convertTo(SupportedFormats format, bool doShare) async {
    // One-shot read of the full history for the export (the windowed event
    // providers stay scoped to what is on screen). Guarded like the home
    // widgets: the app can run in the degraded state where the DB failed to
    // open, in which case there is nothing to export.
    final List<MedEvent> eventList = isDatabaseAvailable
        ? await EventRepository.getAllWithMedication()
        : const <MedEvent>[];
    List<MoodEvent> moodList = [];
    if (addMoods) {
      moodList = await MoodRepository.getAll();
    }

    final String data;
    final String mimeType;
    switch (format) {
      case SupportedFormats.json:
        {
          // Mood data
          Map<String, dynamic> json = {
            "moods": moodList.map((mood) => mood.toJson()).toList(),
          };

          // Medication data
          json["meds"] = (eventList.map((e) => e.toJson()).toList());

          data = jsonEncode(json);
          mimeType = "application/json";
          break;
        }

      case SupportedFormats.csv:
        {
          data = buildCSV(eventList, moodList);
          mimeType = "text/csv";
          break;
        }
    }

    final Uint8List bytes = Uint8List.fromList(utf8.encode(data));
    final String fileName = ExportService.summaryFileName(format.name);
    final List<String> extensions = [format.name];

    final ExportResult result = doShare
        ? await ExportService.shareBytes(
            fileName: fileName,
            bytes: bytes,
            mimeType: mimeType,
            subject: "My summary export",
            dialogTitle: "select_path".tr(),
            allowedExtensions: extensions,
          )
        : await ExportService.exportBytes(
            fileName: fileName,
            bytes: bytes,
            mimeType: mimeType,
            dialogTitle: "select_path".tr(),
            allowedExtensions: extensions,
          );

    if (mounted) {
      showExportResultSnackBar(context, result);
    }
  }

  void showExportDialog(bool doShare) async {
    int? doExport = await showDialog<int>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (_, _) => ExportDialog(
          doShare: doShare,
          changeMoodExport: () {
            setState(() {
              addMoods = !addMoods;
            });
          },
        ),
      ),
    );

    if (doExport == null) {
      return;
    }

    convertTo(SupportedFormats.values[doExport], doShare);
  }

  Future<void> removeEvent(MedEvent diffEvent, MedEvent? previousEvent) async {
    // Edit: rewrite the event row identified by its primary key (falls back
    // to date + medication for legacy rows that were never re-inserted).
    if (previousEvent != null) {
      await EventRepository.update(diffEvent);
    } else {
      // Pure delete
      await EventRepository.delete(diffEvent);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("summary".tr()),
        actions: [
          IconButton(
            tooltip: "graphs".tr(),
            onPressed: showGraph,
            icon: const Icon(Icons.bar_chart),
          ),
          IconButton(
            tooltip: "export_summary".tr(),
            onPressed: () => showExportDialog(false),
            icon: const Icon(Icons.save),
          ),
          IconButton(
            tooltip: "share".tr(),
            onPressed: () => showExportDialog(true),
            icon: const Icon(Icons.share),
          ),
        ],
      ),
      body: SummaryCalendar(removeEvent: removeEvent),
    );
  }
}

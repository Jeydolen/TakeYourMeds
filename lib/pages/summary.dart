import 'dart:io';
import 'dart:convert';

import 'package:path/path.dart' show join;

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/mediastore.dart';
import 'package:take_your_meds/common/mood_event.dart';
import 'package:take_your_meds/common/file_handler.dart';
import 'package:take_your_meds/common/enums/supported_formats.dart';
import 'package:take_your_meds/data/repositories.dart';

import 'package:take_your_meds/pages/graphs.dart';

import 'package:take_your_meds/widgets/export_dialog.dart';
import 'package:take_your_meds/widgets/summary_calendar.dart';

class SummaryPage extends StatefulWidget {
  const SummaryPage({super.key});

  @override
  State<StatefulWidget> createState() => SummaryPageState();
}

class SummaryPageState extends State<SummaryPage> {
  late Future<List<MedEvent>> summary;
  bool addMoods = true;

  /// Re-fetches events when the summary tab becomes active again.
  void refresh() {
    setState(() {
      summary = EventRepository.getAllWithMedication();
    });
  }

  void showGraph() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GraphsPage()),
    );
  }

  Future<String> buildPath(String format) async {
    // Replace spaces and ":" because Windows is shit
    String now = DateTime.now()
        .toString()
        .replaceAll(" ", "_")
        .replaceAll(":", "-");
    Directory? pDir = await getApplicationDocumentsDirectory();

    if (!await pDir.exists()) {
      await pDir.create(recursive: true);
    }

    String fullPath = join(pDir.path, "${now}_summary.$format");
    return fullPath;
  }

  void saveData(String data, String format) async {
    String fullPath = await buildPath(format);
    FileHandler.saveToPath(fullPath, data);

    if (Platform.isAndroid) {
      MediaStore.addItem(
        file: File(fullPath),
        name: "${DateTime.now().toString()}_summary.$format",
      );
    }
  }

  void shareData(String data, String format) async {
    String fullPath = await buildPath(format);

    File(fullPath).writeAsString(data);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(fullPath)], subject: "My summary export"),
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

  void convertTo(SupportedFormats format, bool doShare) async {
    List<MedEvent> eventList = await summary;
    List<MoodEvent> moodList = [];
    if (addMoods) {
      moodList = await MoodRepository.getAll();
    }

    switch (format) {
      case SupportedFormats.json:
        {
          // Mood data
          Map<String, dynamic> json = {
            "moods": moodList.map((mood) => mood.toJson()).toList(),
          };

          // Medication data
          json["meds"] = (eventList.map((e) => e.toJson()).toList());

          String data = jsonEncode(json);
          doShare ? shareData(data, "json") : saveData(data, "json");
          break;
        }

      case SupportedFormats.csv:
        {
          String data = buildCSV(eventList, moodList);
          doShare ? shareData(data, "csv") : saveData(data, "csv");
          break;
        }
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
  void initState() {
    super.initState();

    summary = EventRepository.getAllWithMedication();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<MedEvent>>(
      future: summary,
      builder: (context, snapshot) {
        Widget widget;
        if (snapshot.hasData) {
          widget = SummaryCalendar(
            medEvents: snapshot.data ?? [],
            removeEvent: removeEvent,
          );
        } else if (snapshot.hasError) {
          widget = Center(child: Text('${snapshot.error}'));
        } else {
          widget = const Center(child: CircularProgressIndicator());
        }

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
          body: widget,
        );
      },
    );
  }
}

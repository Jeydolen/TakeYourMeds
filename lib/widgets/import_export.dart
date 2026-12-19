import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/database.dart';
import 'package:take_your_meds/common/file_handler.dart';
import 'package:take_your_meds/common/mediastore.dart';

class ImportExportWidget extends StatefulWidget {
  const ImportExportWidget({super.key});

  @override
  State<StatefulWidget> createState() => ImportExportWidgetState();
}

class ImportExportWidgetState extends State<ImportExportWidget> {
  void showSnackBar(Widget content) {
    final snack = SnackBar(content: content);
    ScaffoldMessenger.of(context).showSnackBar(snack);
  }

  void saveData(String data) async {
    final Uint8List bytes = utf8.encode(data);

    Directory pDir = await getTemporaryDirectory();
    String fullPath = "${pDir.path}/data.json";
    FileHandler.saveToPath(fullPath, data);

    if (Platform.isAndroid) {
      MediaStore.addItem(file: File(fullPath), name: "data.json");
      return;
    }

    // file_picker opens the save dialog and writes the bytes itself.
    final Uri? outputFile = await FilePicker.saveFile(
      fileName: "take_your_meds_data.json",
      bytes: bytes,
      mimeType: "application/json",
      dialogTitle: "select_path".tr(),
      initialDirectory: (await getDownloadsDirectory())?.path,
    );

    if (outputFile == null) {
      // User canceled the picker
      showSnackBar(Text("aborted".tr()));
      return;
    }
  }

  void export() async {
    /*
    List<dynamic> meds = await Utils.fetchMeds();
    List<dynamic> moods = await Utils.fetchMoods();
    List<dynamic> reminders = await Utils.fetchReminders();
    */

    List<dynamic> meds = await DatabaseHandler().selectAll("meds");
    List<dynamic> events = await DatabaseHandler().selectAll("events");
    List<dynamic> moods = await DatabaseHandler().selectAll("moods");
    List<dynamic> reminders = await DatabaseHandler().selectAll("reminders");

    Map<String, dynamic> allData = {
      "meds": meds,
      "events": events,
      "moods": moods,
      "reminders": reminders,
    };

    // Duplicate of summary.saveData()
    saveData(jsonEncode(allData));
  }

  void import() async {
    // Legacy JSON import (data files from v1.x of the app). Not implemented
    // yet; see git history for the previous draft.
    // TODO: Implement import of exported data files.
    return;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        //TextButton(onPressed: import, child: const Text("import").tr()),
        TextButton(onPressed: export, child: const Text("export_data").tr()),
      ],
    );
  }
}

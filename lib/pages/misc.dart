import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/widgets/moods.dart';
import 'package:take_your_meds/widgets/import_export.dart';
import 'package:take_your_meds/widgets/reset_database.dart';

class MiscPage extends StatefulWidget {
  const MiscPage({super.key});

  static void reloadPage(BuildContext context) {
    // Null-safe: the misc page hosts the data tools, but tests (and any
    // future host) may build them standalone.
    context.findAncestorStateOfType<MiscPageState>()?.reloadPage();
  }

  @override
  State<StatefulWidget> createState() => MiscPageState();
}

class MiscPageState extends State<MiscPage> {
  Key key = UniqueKey();

  void reloadPage() {
    setState(() {
      key = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Alarms + mood tracker + data tools (import/export, reset)
    return Scaffold(
      key: key,
      appBar: AppBar(title: const Text("misc").tr()),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: const [
          MoodsWidget(),
          ImportExportWidget(),
          ResetDatabaseWidget(),
        ],
      ),
    );
  }
}

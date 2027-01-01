import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/widgets/moods.dart';
import 'package:take_your_meds/widgets/import_export.dart';
import 'package:take_your_meds/widgets/reset_database.dart';

class MiscPage extends StatelessWidget {
  const MiscPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Data widgets rebuilt here read the shared providers, so a reset or an
    // import is reflected automatically without a page-level reload hack.
    return Scaffold(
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

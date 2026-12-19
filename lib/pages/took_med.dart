import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/common/utils.dart';
import 'package:take_your_meds/widgets/meds_list.dart';

class TookMedPage extends StatefulWidget {
  const TookMedPage({super.key});

  @override
  State<StatefulWidget> createState() => TookMedPageState();
}

class TookMedPageState extends State<TookMedPage> {
  List<dynamic>? meds;

  @override
  void initState() {
    super.initState();
    getMeds();
  }

  Future<void> getMeds() async {
    final fetched = await Utils.fetchMeds();

    if (!mounted) {
      return;
    }

    setState(() {
      meds = fetched;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (meds == null) {
      return const CircularProgressIndicator();
    }

    return MedsList(json: meds ?? []);
  }
}

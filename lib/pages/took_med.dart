import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/meds_list.dart';

class TookMedPage extends StatefulWidget {
  const TookMedPage({super.key});

  @override
  State<StatefulWidget> createState() => TookMedPageState();
}

class TookMedPageState extends State<TookMedPage> {
  List<Medication>? meds;

  @override
  void initState() {
    super.initState();
    getMeds();
  }

  Future<void> getMeds() async {
    final fetched = await MedRepository.getAll();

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
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return MedsList(medications: meds ?? []);
  }
}

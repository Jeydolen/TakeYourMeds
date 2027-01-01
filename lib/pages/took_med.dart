import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/data/providers.dart';
import 'package:take_your_meds/widgets/meds_list.dart';

class TookMedPage extends ConsumerWidget {
  const TookMedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Medication>> asyncMeds = ref.watch(medsProvider);

    if (asyncMeds.isLoading && !asyncMeds.hasValue) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (asyncMeds.hasError && !asyncMeds.hasValue) {
      return Scaffold(body: Center(child: Text('${asyncMeds.error}')));
    }

    return const MedsList();
  }
}

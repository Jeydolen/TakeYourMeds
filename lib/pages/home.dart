import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:take_your_meds/widgets/last_med_taken.dart';
import 'package:take_your_meds/widgets/clock_button.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  void addMed(BuildContext context) {
    Navigator.pushNamed(context, '/add_med');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            // Both widgets refresh from the shared providers: returning from
            // a pushed route no longer needs to force a rebuild.
            ClockButton(),
            LastMedTaken(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: "home_add_med_fab",
        tooltip: "add_med".tr(),
        onPressed: () => addMed(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}

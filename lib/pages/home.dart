import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:take_your_meds/common/route_observer.dart';
import 'package:take_your_meds/widgets/last_med_taken.dart';
import 'package:take_your_meds/widgets/clock_button.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with RouteAware {
  Key key = UniqueKey();
  ModalRoute<dynamic>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route != null && route != _route) {
      appRouteObserver.unsubscribe(this);
      appRouteObserver.subscribe(this, route);
      _route = route;
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  /// Called when a route pushed above the home shell is popped (for example
  /// the alarm page opened from a notification). The medication event may
  /// have changed there, so recreate [LastMedTaken] to reload its data.
  @override
  void didPopNext() {
    rebuild();
  }

  void addMed() async {
    Navigator.pushNamed(context, '/add_med');
  }

  void rebuild() {
    // Rebuild last med taken
    setState(() {
      key = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClockButton(rebuild),
            LastMedTaken(key: key),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: "home_add_med_fab",
        tooltip: "add_med".tr(),
        onPressed: addMed,
        child: const Icon(Icons.add),
      ),
    );
  }
}

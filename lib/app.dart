import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/pages/home.dart';
import 'package:take_your_meds/pages/misc.dart';
import 'package:take_your_meds/pages/reminders.dart';
import 'package:take_your_meds/pages/summary.dart';
import 'package:take_your_meds/widgets/navigation_bar.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  int _selectedId = 0;
  final Set<int> _loadedTabs = <int>{0};
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = const <Widget>[
      HomePage(),
      SummaryPage(),
      RemindersPage(),
      MiscPage(),
    ];
  }

  void change(int index) {
    if (index == _selectedId) {
      return;
    }

    setState(() {
      _selectedId = index;
      _loadedTabs.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedId,
        children: <Widget>[
          for (int i = 0; i < _pages.length; i++)
            if (_loadedTabs.contains(i)) _pages[i] else const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: AppNavigationBar(
        currentIndex: _selectedId,
        onDestinationSelected: change,
      ),
    );
  }
}

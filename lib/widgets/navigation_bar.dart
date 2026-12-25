import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: onDestinationSelected,
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home),
          label: "home".tr(),
        ),
        NavigationDestination(
          icon: const Icon(Icons.preview_outlined),
          selectedIcon: const Icon(Icons.preview),
          label: "summary".tr(),
        ),
        NavigationDestination(
          icon: const Icon(Icons.alarm_outlined),
          selectedIcon: const Icon(Icons.alarm),
          label: "reminders".tr(),
        ),
        NavigationDestination(
          icon: const Icon(Icons.miscellaneous_services_outlined),
          selectedIcon: const Icon(Icons.miscellaneous_services),
          label: "other".tr(),
        ),
      ],
    );
  }
}

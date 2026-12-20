import 'package:material_ui/material_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// import 'package:flutter_native_timezone/flutter_native_timezone.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:take_your_meds/data/app_database.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:take_your_meds/app.dart';

import 'package:take_your_meds/common/theme/theme.dart';
import 'package:take_your_meds/common/theme/dark_theme.dart';

import 'package:take_your_meds/pages/alarm.dart';
import 'package:take_your_meds/pages/add_med.dart';
import 'package:take_your_meds/pages/took_med.dart';
import 'package:take_your_meds/pages/add_reminder.dart';
import 'package:take_your_meds/pages/expanded_summary.dart';
import 'package:take_your_meds/pages/took_med_presentation.dart';

FlutterLocalNotificationsPlugin flnp = FlutterLocalNotificationsPlugin();
// initialise the plugin. app_icon needs to be a added as a drawable resource to the Android head project
const AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/launcher_icon');

const WindowsInitializationSettings initializationSettingsWin =
    WindowsInitializationSettings(
      appName: "take_your_meds",
      appUserModelId: "Jeydolen.TakeYourMeds",
      guid: "9cb68492-c579-4d1c-bad9-18121fb92a67",
    );

const InitializationSettings initializationSettings = InitializationSettings(
  android: initializationSettingsAndroid,
  windows: initializationSettingsWin,
);

Future onSelectNotification(String? payload) async {
  await Navigator.push(
    Main.navKey.currentState!.context,
    MaterialPageRoute(builder: (_) => Alarm(payload: payload)),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize database. Awaited so that plugin channels (notably on desktop)
  // are available when the database is opened, and ready before the first
  // frame queries it. Failures are logged by initAppDatabase() and surface
  // through isDatabaseAvailable(), letting the app degrade gracefully instead
  // of crashing during startup — same contract as the previous sqflite setup.
  await initAppDatabase();

  // await flnp.initialize(
  //   initializationSettings,
  //   onDidReceiveNotificationResponse: (details) {
  //     onSelectNotification(details.payload);
  //   },
  // );
  await EasyLocalization.ensureInitialized();
  tz.initializeTimeZones();

  final currentTimeZone = await FlutterTimezone.getLocalTimezone();

  tz.setLocalLocation(tz.getLocation(currentTimeZone.identifier));

  runApp(
    EasyLocalization(
      path: 'assets/translations',
      supportedLocales: const [Locale('fr'), Locale('en')],
      fallbackLocale: const Locale('en'),
      child: const Main(),
    ),
  );
}

class Main extends StatelessWidget {
  static final navKey = GlobalKey<NavigatorState>();

  const Main({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navKey,
      key: key,
      title: 'Take your meds',
      localizationsDelegates: [
        ...context.localizationDelegates,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      theme: theme,
      darkTheme: darkTheme,
      initialRoute: '/',
      routes: {
        '/': (_) => const App(),
        '/add_med': (_) => const AddMedPage(),
        '/took_med': (_) => const TookMedPage(),
        '/med_presentation': (_) => const TookMedPresentationPage(),
        '/add_alarm': (_) => const AddReminderPage(),
        '/expanded_summary': (_) => const ExpandedSummaryPage(),
        '/alarm': (_) => const Alarm(),
      },
    );
  }
}

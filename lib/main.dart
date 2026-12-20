import 'dart:developer';

import 'package:material_ui/material_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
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

final FlutterLocalNotificationsPlugin flnp = FlutterLocalNotificationsPlugin();

// initialise the plugin. app_icon needs to be a added as a drawable resource to the Android head project
const AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/launcher_icon');

// The GUID identifies this app's notification activation callback on Windows;
// regenerating it is safe, but keep the same one so existing scheduled toasts
// stay attached to this app. `groupName` is required for packaged-less apps:
// without it Windows cannot cancel a shown toast by id (see the plugin's
// WindowsInitializationSettings docs).
const WindowsInitializationSettings initializationSettingsWin =
    WindowsInitializationSettings(
      appName: "take_your_meds",
      appUserModelId: "Jeydolen.TakeYourMeds",
      guid: "9cb68492-c579-4d1c-bad9-18121fb92a67",
      groupName: "TakeYourMeds",
    );

const InitializationSettings initializationSettings = InitializationSettings(
  android: initializationSettingsAndroid,
  windows: initializationSettingsWin,
);

Future onSelectNotification(String? payload) async {
  final BuildContext? context = Main.navKey.currentState?.context;

  if (context == null || !context.mounted) {
    // App was not ready yet when the tap arrived (cold start race): fall back
    // to the route table once the navigator is alive.
    return;
  }

  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => Alarm(payload: payload)),
  );
}

/// Initializes the notifications plugin and asks Android for the runtime
/// `POST_NOTIFICATIONS` permission it needs on API 33+.
///
/// Failures are logged instead of rethrown so a broken notification stack
/// degrades to "no reminders" rather than crashing startup — same contract as
/// [initAppDatabase] above. Returns whether scheduling can proceed.
Future<bool> initializeNotifications() async {
  try {
    await flnp.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse details) {
        onSelectNotification(details.payload);
      },
    );

    if (defaultTargetPlatform == TargetPlatform.android) {
      // Android 13+ silently drops notifications without this permission;
      // older releases ignore the request. [flnp] is the same singleton
      // instance NotificationHandler schedules through.
      final AndroidFlutterLocalNotificationsPlugin? android = flnp
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
      await android?.requestNotificationsPermission();
    }

    return true;
  } catch (error) {
    log("Failed to initialize notifications: $error");
    return false;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize database. Awaited so that plugin channels (notably on desktop)
  // are available when the database is opened, and ready before the first
  // frame queries it. Failures are logged by initAppDatabase() and surface
  // through isDatabaseAvailable(), letting the app degrade gracefully instead
  // of crashing during startup — same contract as the previous sqflite setup.
  await initAppDatabase();

  final bool notificationsReady = await initializeNotifications();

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

  if (!notificationsReady) {
    return;
  }

  // Reminder titles/bodies are localized, and easy_localization only loads its
  // translations once the app builds — so restore must wait for the first frame
  // instead of running before runApp(). Fire-and-forget on purpose: startup
  // stays responsive and failures are logged by the restore itself.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    App.restoreScheduledReminders();
  });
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
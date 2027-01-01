import 'dart:developer';

// awesome_notifications also exports a `NotificationHandler` typedef that
// collides with the app's own NotificationHandler class: hide it here.
import 'package:awesome_notifications/awesome_notifications.dart'
    hide NotificationHandler;
import 'package:material_ui/material_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:take_your_meds/data/app_database.dart';

import 'package:take_your_meds/app.dart';

import 'package:take_your_meds/common/notification_handler.dart';
import 'package:take_your_meds/common/reminder_scheduler.dart';
import 'package:take_your_meds/common/route_observer.dart';
import 'package:take_your_meds/common/theme/theme.dart';
import 'package:take_your_meds/common/theme/dark_theme.dart';

import 'package:take_your_meds/pages/alarm.dart';
import 'package:take_your_meds/pages/add_med.dart';
import 'package:take_your_meds/pages/took_med.dart';
import 'package:take_your_meds/pages/add_reminder.dart';
import 'package:take_your_meds/pages/expanded_summary.dart';
import 'package:take_your_meds/pages/took_med_presentation.dart';

/// Initializes the notifications plugin and asks Android for the runtime
/// `POST_NOTIFICATIONS` permission it needs on API 33+.
///
/// Failure is logged instead of rethrown so a broken notification stack
/// degrades to "no reminders" rather than crashing startup — same contract as
/// [initAppDatabase] above. Returns whether scheduling can proceed.
Future<bool> initializeNotifications() async {
  try {
    await AwesomeNotifications().initialize(
      // No explicit default icon: each platform falls back to the app's own
      // icon (Android launcher icon, Windows AUMID registration, desktop
      // toast defaults), so no resource string has to resolve on every OS.
      null,
      [
        NotificationChannel(
          channelKey: NotificationHandler.channelKey,
          channelName: 'User reminder',
          channelDescription: 'Medication reminders for scheduled doses',
          importance: NotificationImportance.High,
        ),
      ],
    );

    // Events only start flowing once a listener is registered. The callback
    // must be static/top-level and keep the vm:entry-point pragma so the
    // background isolate (app killed at tap time) can run it too.
    await AwesomeNotifications().setListeners(
      onActionReceivedMethod: _onNotificationTapped,
    );

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      // Android 13+ silently drops notifications without this permission;
      // older releases ignore the request.
      try {
        await AwesomeNotifications().requestPermissionToSendNotifications(
          channelKey: NotificationHandler.channelKey,
        );
      } catch (error) {
        log('Failed to request notification permissions: $error');
      }
    }

    return true;
  } catch (error) {
    log("Failed to initialize notifications: $error");
    return false;
  }
}

/// Opens the [Alarm] page for a tap on a medication reminder, carrying the
/// medication uid so the page can show which med it belongs to. awn payloads
/// are `Map<String, String?>`; the old flnp payload was the plain uid string.
void _openAlarmPage(dynamic payload) {
  final BuildContext? context = Main.navKey.currentState?.context;

  if (context == null || !context.mounted) {
    // App was not ready yet when the tap arrived: nothing to push onto. The
    // cold-start path below retries this from the initial-action handler.
    return;
  }

  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => Alarm(payload: payload)));
}

/// Notification taps that arrive while the app is alive land here (registered
/// via [AwesomeNotifications.setListeners]). Listeners must be static and
/// annotated with `@pragma('vm:entry-point')`.
@pragma('vm:entry-point')
Future<void> _onNotificationTapped(ReceivedAction action) async {
  final String? medUid = _medUidFromPayload(action.payload);

  if (medUid == null) {
    return;
  }

  _openAlarmPage(medUid);
}

/// Extracts the medication uid carried by a scheduled reminder's payload.
String? _medUidFromPayload(Map<String, String?>? payload) {
  return payload?['medUid'];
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

  // A reminder tap that started the app while it was killed cannot reach the
  // listener above (no listeners existed yet): awesome_notifications stashes
  // the action, and this retrieves it once — after the plugin is initialized
  // and before the first frame, so the navigator can be ready by the time the
  // post-frame callback below pushes the page. Android-only; other platforms
  // have no equivalent cold-start path.
  ReceivedAction? launchAction;

  if (notificationsReady &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android) {
    try {
      launchAction = await AwesomeNotifications().getInitialNotificationAction(
        removeFromActionEvents: true,
      );
    } catch (error) {
      log('Failed to read initial notification action: $error');
    }
  }

  await EasyLocalization.ensureInitialized();

  runApp(
    // Phase 0 of the Riverpod migration: the ProviderScope is the container
    // that will hold the app's providers. It changes no behavior on its own —
    // it just gives the widget tree a place to read providers from later.
    ProviderScope(
      child: EasyLocalization(
        path: 'assets/translations',
        supportedLocales: const [Locale('fr'), Locale('en')],
        fallbackLocale: const Locale('en'),
        child: const Main(),
      ),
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
    ReminderScheduler.restoreScheduledReminders();

    final ReceivedAction? action = launchAction;

    if (action != null) {
      final String? medUid = _medUidFromPayload(action.payload);

      if (medUid != null) {
        _openAlarmPage(medUid);
      }
    }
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
      navigatorObservers: <NavigatorObserver>[appRouteObserver],
      initialRoute: '/',
      routes: {
        '/': (_) => const App(),
        '/add_med': (_) => const AddMedPage(),
        '/edit_med': (_) => const AddMedPage(),
        '/took_med': (_) => const TookMedPage(),
        '/med_presentation': (_) => const TookMedPresentationPage(),
        '/add_alarm': (_) => const AddReminderPage(),
        '/expanded_summary': (_) => const ExpandedSummaryPage(),
        '/alarm': (_) => const Alarm(),
      },
    );
  }
}

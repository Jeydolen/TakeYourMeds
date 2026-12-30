// Dialog-flow tests for the misc page "reset database" action. See
// lib/widgets/reset_database.dart.
import 'package:drift/native.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart'
    show MethodCall, MethodChannel, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:take_your_meds/data/app_database.dart';
import 'package:take_your_meds/widgets/reset_database.dart';

/// In-memory database with one medication, so a confirmed reset has
/// something to delete.
Future<AppDatabase> _seededDatabase() async {
  final AppDatabase database = AppDatabase(NativeDatabase.memory());
  await database
      .into(database.meds)
      .insert(
        MedCompanion.insert(
          uid: 'uid-1',
          name: 'Ibuprofen',
          dose: 500,
          unit: 'mg',
          orderInt: 0,
        ),
      );
  return database;
}

Future<void> _pumpResetWidget(WidgetTester tester, AppDatabase database) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});

  // The rootBundle asset cache leaks an unresolved future across tests under
  // fake-async (every test after the first would hang on Localizations), so
  // evict the translation asset to force a fresh load within this test.
  rootBundle.evict('assets/translations/en.json');

  await EasyLocalization.ensureInitialized();

  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const <Locale>[Locale('en')],
      path: 'assets/translations',
      child: Builder(
        builder: (BuildContext context) => MaterialApp(
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          home: Scaffold(body: ResetDatabaseWidget(database: database)),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  const MethodChannel notificationsChannel = MethodChannel(
    'awesome_notifications',
  );
  final List<String> nativeCalls = <String>[];

  setUp(() {
    nativeCalls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notificationsChannel, (
          MethodCall call,
        ) async {
          nativeCalls.add(call.method);
          return true;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notificationsChannel, null);
  });

  testWidgets('canceling the dialog keeps the data', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await _seededDatabase();
    addTearDown(database.close);

    await _pumpResetWidget(tester, database);

    await tester.tap(find.text('Reset database'));
    await tester.pumpAndSettle();

    // Confirmation dialog is up, with the two usual buttons.
    expect(find.text('Reset the database?'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Reset the database?'), findsNothing);
    expect(find.text('Database reset.'), findsNothing);

    // Nothing was touched, and no alarm was cancelled.
    expect(await database.select(database.meds).get(), hasLength(1));
    expect(nativeCalls, isEmpty);
  });

  testWidgets('confirming wipes the database and reports it', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await _seededDatabase();
    addTearDown(database.close);

    await _pumpResetWidget(tester, database);

    await tester.tap(find.text('Reset database'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    // Feedback snackbar shown, dialog gone.
    expect(find.text('Database reset.'), findsOneWidget);
    expect(find.text('Reset the database?'), findsNothing);

    // Every table is empty.
    expect(await database.select(database.meds).get(), isEmpty);
    expect(await database.select(database.events).get(), isEmpty);
    expect(await database.select(database.moods).get(), isEmpty);
    expect(await database.select(database.reminders).get(), isEmpty);

    // Scheduled alarm notifications were dropped.
    expect(nativeCalls, contains('cancelAllSchedules'));
  });
}

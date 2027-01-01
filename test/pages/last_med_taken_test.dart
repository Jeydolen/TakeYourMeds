// LastMedTaken used to be recreated by a UniqueKey/didPopNext hack in
// HomePage whenever a route was popped above it. It is now derived from the
// single-row lastEventProvider/lastFavoriteEventProvider streams, so the UI
// updates as soon as an event is stored — no navigation needed. See
// lib/widgets/last_med_taken.dart.
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart'
    show MethodCall, MethodChannel, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/data/app_database.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/last_med_taken.dart';

// The global appDatabase opens its file lazily once: every step must point
// path_provider at the same directory for the duration of this file.
final Directory _tempDir = Directory.systemTemp.createTempSync('tam_last_med');

void _mockPathProvider() {
  const MethodChannel pathChannel = MethodChannel(
    'plugins.flutter.io/path_provider',
  );
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(pathChannel, (MethodCall call) async {
        if (call.method == 'getApplicationDocumentsDirectory') {
          return _tempDir.path;
        }
        return null;
      });
}

Future<void> _pumpLastMedTaken(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});

  // The rootBundle asset cache leaks an unresolved future across tests under
  // fake-async (every test after the first would hang on Localizations), so
  // evict the translation asset to force a fresh load within this test.
  rootBundle.evict('assets/translations/en.json');
  await EasyLocalization.ensureInitialized();

  await tester.pumpWidget(
    ProviderScope(
      child: EasyLocalization(
        supportedLocales: const <Locale>[Locale('en')],
        path: 'assets/translations',
        child: Builder(
          builder: (BuildContext context) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            home: const Scaffold(body: LastMedTaken()),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('updates reactively when an event is recorded', (
    WidgetTester tester,
  ) async {
    _mockPathProvider();
    await initAppDatabase();
    expect(isDatabaseAvailable, isTrue);
    await DatabaseRepository.resetAll(appDatabase);

    final Medication first = await MedRepository.insert(
      Medication(
        'Med A',
        500,
        Unit.mg,
        '/',
        'uid-a',
        favorite: true,
        orderInt: 0,
      ),
    );
    final Medication second = await MedRepository.insert(
      Medication('Med B', 250, Unit.mg, '/', 'uid-b', orderInt: 1),
    );
    await EventRepository.insert(
      MedEvent(first, 1, DateTime(2026, 12, 19, 8, 30), '/'),
    );

    await _pumpLastMedTaken(tester);

    expect(find.textContaining('Last med: 1 x mg Med A at'), findsOneWidget);
    expect(
      find.textContaining('Last important med: 1 x mg Med A at'),
      findsOneWidget,
    );

    // A new event recorded elsewhere (e.g. from the "took med" route) reaches
    // the home widget through the shared stream with no navigation refresh.
    await EventRepository.insert(
      MedEvent(second, 2, DateTime(2026, 12, 19, 9, 45), '/'),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Last med: 2 x mg Med B at'), findsOneWidget);
    // Med B is not a favorite: the favorite line stays on Med A.
    expect(
      find.textContaining('Last important med: 1 x mg Med A at'),
      findsOneWidget,
    );

    // Unmount the scope and flush drift's zero-delay stream cleanup timer
    // before the test binding checks for pending timers.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}

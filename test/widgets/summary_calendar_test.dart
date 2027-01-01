import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/theme/theme.dart';
import 'package:take_your_meds/data/providers.dart';
import 'package:take_your_meds/widgets/summary_calendar.dart';

/// Pumps [SummaryCalendar] with a controllable events stream and returns its
/// controller so tests can push new event lists (what drift does in
/// production after a write). The override sits at the family level, so the
/// calendar's computed grid windows don't matter: every window key resolves
/// to the same controller. Switching view or month creates a new family
/// member, so each subscriber replays the latest list before following the
/// controller — a bare broadcast stream would leave new members loading
/// forever (broadcast buffers nothing for late listeners).
Future<StreamController<List<MedEvent>>> _pumpCalendar(
  WidgetTester tester, {
  List<MedEvent> medEvents = const <MedEvent>[],
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  // The rootBundle asset cache leaks an unresolved future across tests under
  // fake-async (every test after the first would hang on Localizations), so
  // evict the translation asset to force a fresh load within this test.
  rootBundle.evict('assets/translations/en.json');
  await EasyLocalization.ensureInitialized();

  final StreamController<List<MedEvent>> controller =
      StreamController<List<MedEvent>>.broadcast();
  addTearDown(controller.close);

  // Last list handed to the calendar; replayed to every new subscriber.
  List<MedEvent> latest = medEvents;
  final List<MedEvent> current = List<MedEvent>.of(medEvents);

  Stream<List<MedEvent>> replayLatest() async* {
    yield latest;
    yield* controller.stream;
  }

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        eventsWindowProvider.overrideWith(
          (Ref ref, (DateTime, DateTime) window) => replayLatest(),
        ),
      ],
      child: EasyLocalization(
        supportedLocales: const <Locale>[Locale('en')],
        path: 'assets/translations',
        child: Builder(
          builder: (BuildContext context) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            theme: buildAppTheme(lightColorScheme),
            home: Scaffold(
              body: SummaryCalendar(
                removeEvent: (MedEvent event, MedEvent? previousEvent) {
                  if (previousEvent == null) {
                    current.remove(event);
                  } else {
                    final int index = current.indexOf(previousEvent);
                    if (index != -1) {
                      current[index] = event;
                    }
                  }
                  latest = List<MedEvent>.of(current);
                  controller.add(latest);
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

SegmentedButton<CalendarView> _segmentedButton(WidgetTester tester) {
  return tester.widget<SegmentedButton<CalendarView>>(
    find.byType(SegmentedButton<CalendarView>),
  );
}

void main() {
  testWidgets(
    'month/week control shows both options and highlights selection',
    (WidgetTester tester) async {
      await _pumpCalendar(tester);

      expect(find.byType(SegmentedButton<CalendarView>), findsOneWidget);
      expect(find.text('Month'), findsOneWidget);
      expect(find.text('Week'), findsOneWidget);
      expect(_segmentedButton(tester).selected, <CalendarView>{
        CalendarView.month,
      });

      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();

      expect(_segmentedButton(tester).selected, <CalendarView>{
        CalendarView.week,
      });

      await tester.tap(find.text('Month'));
      await tester.pumpAndSettle();

      expect(_segmentedButton(tester).selected, <CalendarView>{
        CalendarView.month,
      });
    },
  );

  testWidgets(
    'switching month and week repeatedly does not move the calendar',
    (WidgetTester tester) async {
      await _pumpCalendar(tester);

      final String monthLabel = DateFormat.yMMM('en').format(DateTime.now());
      expect(find.text(monthLabel), findsOneWidget);

      for (int i = 0; i < 3; i++) {
        await tester.tap(find.text('Week'));
        await tester.pumpAndSettle();
        expect(_segmentedButton(tester).selected, <CalendarView>{
          CalendarView.week,
        });

        await tester.tap(find.text('Month'));
        await tester.pumpAndSettle();
        expect(_segmentedButton(tester).selected, <CalendarView>{
          CalendarView.month,
        });
        expect(find.text(monthLabel), findsOneWidget);
      }
    },
  );

  testWidgets('refreshes the day events when the provider emits new events', (
    WidgetTester tester,
  ) async {
    final StreamController<List<MedEvent>> controller = await _pumpCalendar(
      tester,
    );
    expect(find.text('Med A'), findsNothing);

    final Medication medication = Medication(
      'Med A',
      500,
      Unit.mg,
      '/',
      'uid-1',
    );
    final MedEvent event = MedEvent(medication, 1, DateTime.now(), 'reason');

    controller.add(<MedEvent>[event]);
    await tester.pumpAndSettle();

    expect(find.text('Med A'), findsOneWidget);
  });

  testWidgets(
    'deleting an event updates both the day list and calendar marker',
    (WidgetTester tester) async {
      final Medication medication = Medication(
        'Med A',
        500,
        Unit.mg,
        '/',
        'uid-1',
      );
      final MedEvent event = MedEvent(medication, 1, DateTime.now(), 'reason');

      await _pumpCalendar(tester, medEvents: <MedEvent>[event]);

      final Finder marker = find.byWidgetPredicate(
        (Widget widget) =>
            widget is Semantics && widget.properties.label == '1 event',
      );
      expect(find.text('Med A'), findsOneWidget);
      expect(marker, findsOneWidget);

      await tester.longPress(find.text('Med A'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Med A'), findsNothing);
      expect(marker, findsNothing);
    },
  );
}

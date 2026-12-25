import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/theme/theme.dart';
import 'package:take_your_meds/widgets/summary_calendar.dart';

class _FixtureAssetLoader extends AssetLoader {
  const _FixtureAssetLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return const <String, dynamic>{
      'month': 'Month',
      'week': 'Week',
      'expand_summary': 'Expand summary for current day',
      'del_event_title': 'Delete event?',
      'del_event': 'Delete {}x {} of {} at {}?',
      'cancel': 'Cancel',
      'delete': 'Delete',
    };
  }
}

Future<void> _pumpCalendar(
  WidgetTester tester, {
  List<MedEvent> medEvents = const <MedEvent>[],
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await EasyLocalization.ensureInitialized();

  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const <Locale>[Locale('fr'), Locale('en')],
      path: 'assets/translations',
      assetLoader: const _FixtureAssetLoader(),
      child: Builder(
        builder: (BuildContext context) => MaterialApp(
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          theme: buildAppTheme(lightColorScheme),
          home: Scaffold(
            body: SummaryCalendar(medEvents: medEvents, removeEvent: (_, _) {}),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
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

  testWidgets('refreshes the day events when new events are supplied', (
    WidgetTester tester,
  ) async {
    await _pumpCalendar(tester);
    expect(find.text('Med A'), findsNothing);

    final Medication medication = Medication(
      'Med A',
      500,
      Unit.mg,
      '/',
      'uid-1',
    );
    final MedEvent event = MedEvent(medication, 1, DateTime.now(), 'reason');

    await _pumpCalendar(tester, medEvents: <MedEvent>[event]);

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

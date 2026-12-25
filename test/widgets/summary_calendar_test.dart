import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    };
  }
}

Future<void> _pumpCalendar(WidgetTester tester) async {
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
            body: SummaryCalendar(medEvents: const [], removeEvent: (_, _) {}),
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
}

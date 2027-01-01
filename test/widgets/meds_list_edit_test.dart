// Tests for the edit mode of MedsList ("Prise de medicament" page):
// card tap opens the edit page, edit-mode affordances (border + hint) are
// shown only while editing, and the delete button keeps working. See
// lib/widgets/meds_list.dart.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:take_your_meds/data/providers.dart';
import 'package:take_your_meds/widgets/meds_list.dart';

import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/medication.dart';

final List<Medication> _meds = <Medication>[
  Medication('Med A', 500, Unit.mg, '/', 'uid-1'),
  Medication('Med B', 250, Unit.mg, '/', 'uid-2'),
];

/// Records the route name and arguments of every pushed route so the tests
/// can assert which page a card tap navigates to.
class _RouteRecorder extends NavigatorObserver {
  String? routeName;
  Object? arguments;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    routeName = route.settings.name;
    arguments = route.settings.arguments;
  }
}

Future<void> _pumpMedsList(
  WidgetTester tester, {
  List<Medication>? medications,
  _RouteRecorder? recorder,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});

  // The rootBundle asset cache leaks an unresolved future across tests under
  // fake-async (every test after the first would hang on Localizations), so
  // evict the translation asset to force a fresh load within this test.
  rootBundle.evict('assets/translations/en.json');

  await EasyLocalization.ensureInitialized();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        medsProvider.overrideWith(
          (Ref ref) => Stream<List<Medication>>.value(medications ?? _meds),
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
            theme: ThemeData(platform: TargetPlatform.linux),
            navigatorObservers: <NavigatorObserver>[?recorder],
            home: const MedsList(),
            routes: <String, WidgetBuilder>{
              '/med_presentation': (_) =>
                  const Scaffold(body: Text('presentation page')),
              '/edit_med': (_) => const Scaffold(body: Text('edit page')),
            },
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('view mode: tapping a card opens the presentation page', (
    WidgetTester tester,
  ) async {
    final _RouteRecorder recorder = _RouteRecorder();
    await _pumpMedsList(tester, recorder: recorder);

    await tester.tap(find.text('Med A'));
    await tester.pumpAndSettle();

    expect(recorder.routeName, '/med_presentation');
    expect(recorder.arguments, _meds.first);
  });

  testWidgets('view mode: no edit-mode affordances are shown', (
    WidgetTester tester,
  ) async {
    await _pumpMedsList(tester);

    // No hint line, and no card carries an explicit outline border.
    expect(find.text('Tap a medication to edit it'), findsNothing);
    for (final Card card in tester.widgetList<Card>(find.byType(Card))) {
      expect(card.shape, isNull);
    }
  });

  testWidgets('edit mode ON: hint shown, cards outlined, tap opens edit', (
    WidgetTester tester,
  ) async {
    final _RouteRecorder recorder = _RouteRecorder();
    await _pumpMedsList(tester, recorder: recorder);

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();

    expect(find.text('Tap a medication to edit it'), findsOneWidget);
    for (final Card card in tester.widgetList<Card>(find.byType(Card))) {
      expect(card.shape, isA<RoundedRectangleBorder>());
      final RoundedRectangleBorder shape =
          card.shape! as RoundedRectangleBorder;
      expect(
        shape.side.color,
        Theme.of(tester.element(find.byType(MedsList))).colorScheme.outline,
      );
      expect(shape.side.width, 1.5);
    }

    await tester.tap(find.text('Med A'));
    await tester.pumpAndSettle();

    expect(recorder.routeName, '/edit_med');
    expect(recorder.arguments, _meds.first);
  });

  testWidgets('edit mode: delete button still opens the removal dialog', (
    WidgetTester tester,
  ) async {
    await _pumpMedsList(tester);

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete).first);
    await tester.pumpAndSettle();

    expect(find.text('Do you really want to remove: Med A ?'), findsOneWidget);
  });

  testWidgets('edit mode OFF again: affordances disappear and tap reopens', (
    WidgetTester tester,
  ) async {
    final _RouteRecorder recorder = _RouteRecorder();
    await _pumpMedsList(tester, recorder: recorder);

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.cancel));
    await tester.pumpAndSettle();

    expect(find.text('Tap a medication to edit it'), findsNothing);
    for (final Card card in tester.widgetList<Card>(find.byType(Card))) {
      expect(card.shape, isNull);
    }

    await tester.tap(find.text('Med A'));
    await tester.pumpAndSettle();

    expect(recorder.routeName, '/med_presentation');
    expect(recorder.arguments, _meds.first);
  });

  testWidgets('drag & drop handles stay intact in view mode', (
    WidgetTester tester,
  ) async {
    await _pumpMedsList(tester);

    expect(find.byIcon(Icons.drag_handle), findsNWidgets(_meds.length));
    expect(
      find.byType(ReorderableDelayedDragStartListener),
      findsNWidgets(_meds.length),
    );
  });
}

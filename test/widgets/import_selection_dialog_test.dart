// Widget tests for the intermediate import selection dialog
// (lib/widgets/import_selection_dialog.dart): defaults, select-all/none,
// category switches and the popped ImportSelection shape.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:take_your_meds/common/data_importer.dart';
import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/mood_event.dart';
import 'package:take_your_meds/common/reminder.dart';
import 'package:take_your_meds/widgets/import_selection_dialog.dart';

// EasyLocalization's default assetLoader (RootBundleAssetLoader) reads the
// real assets/translations/*.json files in widget tests, so no in-memory
// translation fixtures are needed here.

final List<Medication> _meds = <Medication>[
  Medication('Med A', 500, Unit.mg, '/', 'uid-1'),
  Medication('Med B', 250, Unit.mg, '/', 'uid-2'),
];

ParsedData _data({int skipped = 0}) {
  return ParsedData(
    format: ImportFileFormat.v3,
    meds: _meds,
    events: const <ParsedEvent>[],
    moods: const <MoodEvent>[],
    reminders: const <Reminder>[],
    skipped: skipped,
  );
}

/// Mutable box holding the dialog pop result: the showDialog future only
/// completes once the user confirms or cancels, so tests read it afterwards.
class _SelectionHolder {
  ImportSelection? selection;
}

/// Pumps the app around a button that opens the dialog, and returns the
/// holder once the dialog is on screen.
Future<_SelectionHolder> _openDialog(
  WidgetTester tester, {
  int skipped = 0,
}) async {
  final _SelectionHolder holder = _SelectionHolder();

  // EasyLocalization.ensureInitialized() reads the saved locale through
  // SharedPreferences; without a mock the platform call never completes in
  // tests and the whole suite hangs (same setup as the other widget tests).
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
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: Builder(
                  builder: (BuildContext context) => TextButton(
                    onPressed: () async {
                      holder.selection = await showDialog<ImportSelection>(
                        context: context,
                        builder: (_) => ImportSelectionDialog(
                          data: _data(skipped: skipped),
                        ),
                      );
                    },
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  // Let EasyLocalization finish its asynchronous first translation load so
  // the MaterialApp subtree (and its 'open' button) is actually on screen.
  await tester.pumpAndSettle();

  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return holder;
}

List<CheckboxListTile> _checkboxes(WidgetTester tester) {
  return tester
      .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
      .toList();
}

List<SwitchListTile> _switches(WidgetTester tester) {
  return tester
      .widgetList<SwitchListTile>(find.byType(SwitchListTile))
      .toList();
}

void main() {
  testWidgets('everything is selected by default', (WidgetTester tester) async {
    final _SelectionHolder holder = await _openDialog(tester);

    // Every medication checkbox and every category switch is on.
    expect(_checkboxes(tester), hasLength(2));
    expect(
      _checkboxes(tester).every((CheckboxListTile tile) => tile.value ?? false),
      isTrue,
    );
    expect(_switches(tester), hasLength(3));
    expect(
      _switches(tester).every((SwitchListTile tile) => tile.value),
      isTrue,
    );

    // Confirming pops the full selection.
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(holder.selection!.medUids, <String>{'uid-1', 'uid-2'});
    expect(holder.selection!.events, isTrue);
    expect(holder.selection!.moods, isTrue);
    expect(holder.selection!.reminders, isTrue);
  });

  testWidgets('cancel pops no selection', (WidgetTester tester) async {
    final _SelectionHolder holder = await _openDialog(tester);

    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    expect(holder.selection, isNull);
  });

  testWidgets('"select none" clears every medication checkbox', (
    WidgetTester tester,
  ) async {
    final _SelectionHolder holder = await _openDialog(tester);

    await tester.tap(find.widgetWithText(TextButton, 'Select none'));
    await tester.pumpAndSettle();

    expect(
      _checkboxes(
        tester,
      ).every((CheckboxListTile tile) => !(tile.value ?? false)),
      isTrue,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(holder.selection!.medUids, isEmpty);
  });

  testWidgets('"select all" restores every medication checkbox', (
    WidgetTester tester,
  ) async {
    final _SelectionHolder holder = await _openDialog(tester);

    await tester.tap(find.widgetWithText(TextButton, 'Select none'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Select all'));
    await tester.pumpAndSettle();

    expect(
      _checkboxes(tester).every((CheckboxListTile tile) => tile.value ?? false),
      isTrue,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(holder.selection!.medUids, <String>{'uid-1', 'uid-2'});
  });

  testWidgets('unchecking a medication removes it from the selection', (
    WidgetTester tester,
  ) async {
    final _SelectionHolder holder = await _openDialog(tester);

    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(holder.selection!.medUids, <String>{'uid-2'});
  });

  testWidgets('category switches toggle whole sections', (
    WidgetTester tester,
  ) async {
    final _SelectionHolder holder = await _openDialog(tester);

    // Turn the events switch off (first SwitchListTile).
    await tester.tap(find.byType(SwitchListTile).first);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(holder.selection!.events, isFalse);
    expect(holder.selection!.moods, isTrue);
    expect(holder.selection!.reminders, isTrue);
  });

  testWidgets('shows the parsed counts and the skipped report', (
    WidgetTester tester,
  ) async {
    await _openDialog(tester, skipped: 2);

    expect(find.text('Select data to import'), findsOneWidget);
    expect(
      find.text('2 meds · 0 events · 0 moods · 0 reminders'),
      findsOneWidget,
    );
    expect(find.text('2 skipped (invalid or orphaned)'), findsOneWidget);
  });

  testWidgets('warns that existing medications will be overwritten', (
    WidgetTester tester,
  ) async {
    await _openDialog(tester);

    // The merge rewrites the editable fields of medications already in the
    // app (matched on uid): say so upfront, whatever the selection is.
    expect(
      find.text(
        'Medications that already exist in your app will have their name, '
        'dose, unit, notes and color replaced.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('medication titles carry the localized unit', (
    WidgetTester tester,
  ) async {
    await _openDialog(tester);

    // The unit key goes through tr() ("mg" resolves in every locale;
    // e.g. fr turns "drops" into "gouttes").
    expect(find.text('Med A 500 mg'), findsOneWidget);
    expect(find.text('Med B 250 mg'), findsOneWidget);
  });
}

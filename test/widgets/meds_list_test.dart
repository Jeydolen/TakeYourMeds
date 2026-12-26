// Regression tests for the overlap between ReorderableListView's default
// desktop drag handles and the row buttons of MedsList ("Prise de medicament"
// page). See lib/widgets/meds_list.dart.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:take_your_meds/widgets/meds_list.dart';

import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/medication.dart';

/// In-memory translations for the test environment: rootBundle assets are not
/// available in widget tests, and these fixtures mirror the keys used by
/// [MedsList] and its confirmation dialogs (from assets/translations/en.json).
class _FixtureAssetLoader extends AssetLoader {
  const _FixtureAssetLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return const <String, dynamic>{
      'no_meds': 'No medication',
      'took_med_general': 'Taking medication',
      'del_med_title': 'Delete {}?',
      'del_med': 'Are you sure you want to delete this medication?',
      'cancel': 'Cancel',
      'edit': 'Edit',
      'add_med': 'Add medication',
      'delete': 'Delete',
      'add_favorite': 'Add to favorites',
      'remove_favorite': 'Remove from favorites',
      'remove_medication': 'Delete medication',
      'reorder_medication': 'Drag to reorder',
      'del_favorite_title': 'Remove favorite?',
      'del_favorite': 'Remove {} from your favorites?',
      // The unit of every fake medication used below.
      'mg': 'mg',
    };
  }
}

final List<Medication> _meds = <Medication>[
  Medication('Med A', 500, Unit.mg, '/', 'uid-1'),
  Medication('Med B', 250, Unit.mg, '/', 'uid-2', favorite: true),
];

Future<void> _pumpMedsList(
  WidgetTester tester, {
  List<Medication>? medications,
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
          // Simulate a desktop platform: this is where ReorderableListView
          // adds its own default drag handle on top of each row.
          theme: ThemeData(platform: TargetPlatform.linux),
          home: MedsList(medications: medications ?? _meds),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('each row shows exactly one drag handle in view mode', (
    WidgetTester tester,
  ) async {
    await _pumpMedsList(tester);

    // One drag handle icon per medication row: the app draws them itself and
    // no library default handle must be stacked on top of the buttons.
    expect(find.byIcon(Icons.drag_handle), findsNWidgets(_meds.length));
  });

  testWidgets('displays decimal doses without trailing .0', (
    WidgetTester tester,
  ) async {
    await _pumpMedsList(
      tester,
      medications: <Medication>[
        Medication('Med C', 2.5, Unit.mg, '/', 'uid-3'),
        Medication('Med D', 2.0, Unit.mg, '/', 'uid-4'),
      ],
    );

    expect(find.text('2.5 mg'), findsOneWidget);
    expect(find.text('2 mg'), findsOneWidget);
    expect(find.text('2.0 mg'), findsNothing);
  });

  testWidgets('shows an add medication shortcut below the list', (
    WidgetTester tester,
  ) async {
    await _pumpMedsList(tester);

    expect(find.widgetWithText(FilledButton, 'Add medication'), findsOneWidget);
  });

  testWidgets('icon actions expose accessible tooltips', (
    WidgetTester tester,
  ) async {
    await _pumpMedsList(tester);

    expect(find.byTooltip('Add to favorites'), findsOneWidget);
    expect(find.byTooltip('Remove from favorites'), findsOneWidget);
    expect(find.byTooltip('Drag to reorder'), findsNWidgets(_meds.length));

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Delete medication'), findsNWidgets(_meds.length));
  });

  testWidgets('edit mode shows a delete button that is not overlapped', (
    WidgetTester tester,
  ) async {
    await _pumpMedsList(tester);

    // Enter edit mode with the AppBar action.
    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();

    // Each row now has exactly one delete button...
    expect(find.byIcon(Icons.delete), findsNWidgets(_meds.length));

    // ...and no drag handle is left stacked over it.
    expect(find.byIcon(Icons.drag_handle), findsNothing);

    // The delete buttons remain tappable (they open the confirmation dialog)
    // despite reordering being wired through a delayed drag listener on the
    // row.
    await tester.tap(find.byIcon(Icons.delete).first);
    await tester.pumpAndSettle();
    // del_med_title is interpolated with the medication name.
    expect(find.text('Delete Med A?'), findsOneWidget);
  });
}

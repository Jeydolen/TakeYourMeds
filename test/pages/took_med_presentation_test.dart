import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/theme/theme.dart';
import 'package:take_your_meds/pages/took_med_presentation.dart';

/// In-memory translations for the take-medication form.
class _FixtureAssetLoader extends AssetLoader {
  const _FixtureAssetLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return const <String, dynamic>{
      'took_med': 'Took {}',
      'med_name': 'Name: {}',
      'med_dosage': 'Dosage: {} {}',
      'med_notes': 'Notes: {}',
      'mg': 'mg',
      'select_time': 'Change time',
      'change_day': 'Change day',
      'quantity': 'Quantity',
      'reason': 'Reason',
      'no_empty_value': "Value can't be empty!",
      'add_summary': 'Add to summary',
    };
  }
}

Future<void> _pumpPresentation(
  WidgetTester tester, {
  required Medication medication,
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
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      settings: RouteSettings(arguments: medication),
                      builder: (_) => const TookMedPresentationPage(),
                    ),
                  ),
                  child: const Text('Open form'),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.text('Open form'));
  await tester.pumpAndSettle();
}

void main() {
  final Medication medication = Medication(
    'Med A',
    500,
    Unit.mg,
    'Take with water',
    'uid-1',
  );

  testWidgets('form fields use the full available width instead of 50 px', (
    WidgetTester tester,
  ) async {
    await _pumpPresentation(tester, medication: medication);

    expect(find.text('Name: Med A'), findsOneWidget);
    expect(find.text('Dosage: 500 mg'), findsOneWidget);
    expect(find.text('Notes: Take with water'), findsOneWidget);

    final Finder fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    expect(tester.getSize(fields.first).width, greaterThan(300));
    expect(
      tester.getSize(fields.last).width,
      equals(tester.getSize(fields.first).width),
    );
    expect(find.widgetWithText(FilledButton, 'Add to summary'), findsOneWidget);
  });

  testWidgets('empty quantity is rejected with the inline error', (
    WidgetTester tester,
  ) async {
    await _pumpPresentation(tester, medication: medication);

    await tester.enterText(find.byType(TextField).first, '');
    await tester.tap(find.widgetWithText(FilledButton, 'Add to summary'));
    await tester.pump();

    expect(find.text("Value can't be empty!"), findsOneWidget);
  });
}

import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flex_color_picker/flex_color_picker.dart' show ColorPicker;
import 'package:flutter/services.dart' show MethodCall, MethodChannel, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/theme/theme.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/pages/add_med.dart';

Future<void> _pumpAddMed(WidgetTester tester) async {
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
          theme: buildAppTheme(lightColorScheme),
          home: const AddMedPage(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _fieldWithLabel(String label) {
  return find.byWidgetPredicate(
    (Widget widget) =>
        widget is TextField && widget.decoration?.labelText == label,
  );
}

String _fieldText(WidgetTester tester, Finder field) {
  return tester.widget<TextField>(field).controller!.text;
}

/// Mocks path_provider so the global appDatabase (file-backed) can be
/// opened inside a widget test. The temp directory is shared by every test
/// of this file: the global appDatabase opens its connection once and keeps
/// it, so each test must point at the same directory (deleting it between
/// tests would leave the connection writing to a removed file).
Directory? _sharedTempDir;

void _mockPathProvider() {
  _sharedTempDir ??= Directory.systemTemp.createTempSync('tam_db');

  const MethodChannel pathChannel =
      MethodChannel('plugins.flutter.io/path_provider');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(pathChannel, (MethodCall call) async {
    if (call.method == 'getApplicationDocumentsDirectory') {
      return _sharedTempDir!.path;
    }
    return null;
  });
}

Future<void> _pumpEditMed(WidgetTester tester, Medication med) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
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
          theme: buildAppTheme(lightColorScheme),
          routes: <String, WidgetBuilder>{
            '/': (_) => Scaffold(
              body: Builder(
                builder: (BuildContext innerContext) => Center(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pushNamed(
                      innerContext,
                      '/edit_med',
                      arguments: med,
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
            '/edit_med': (_) => const AddMedPage(),
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  tearDownAll(() => _sharedTempDir?.deleteSync(recursive: true));

  testWidgets('dose field uses a decimal keyboard and accepts dot and comma', (
    WidgetTester tester,
  ) async {
    await _pumpAddMed(tester);

    final Finder dose = _fieldWithLabel('Dose');
    expect(
      tester.widget<TextField>(dose).keyboardType,
      const TextInputType.numberWithOptions(decimal: true),
    );

    await tester.enterText(dose, '2,5');
    expect(_fieldText(tester, dose), '2,5');

    await tester.enterText(dose, '2.5');
    expect(_fieldText(tester, dose), '2.5');
  });

  testWidgets('dose input rejects letters, signs and multiple separators', (
    WidgetTester tester,
  ) async {
    await _pumpAddMed(tester);

    final Finder dose = _fieldWithLabel('Dose');
    await tester.enterText(dose, '2,5');

    for (final String invalid in <String>[
      '2,5,3',
      '2.5.3',
      'abc',
      '-2',
      '2e3',
    ]) {
      await tester.enterText(dose, invalid);
      expect(
        _fieldText(tester, dose),
        '2,5',
        reason: '"$invalid" should be rejected by the input formatter',
      );
    }
  });

  testWidgets('decimal dose is validated and saved as a double', (
    WidgetTester tester,
  ) async {
    await _pumpAddMed(tester);

    await tester.enterText(_fieldWithLabel('Name'), 'Aspirine');
    await tester.enterText(_fieldWithLabel('Dose'), '2,5');
    await tester.pump();

    final FormState form = tester.state<FormState>(find.byType(Form));
    expect(form.validate(), isTrue);

    form.save();

    final AddMedPageState page = tester.state<AddMedPageState>(
      find.byType(AddMedPage),
    );
    expect(page.formData['dose'], 2.5);
    expect(page.formData['dose'], isA<double>());
    expect(page.formData['name'], 'Aspirine');
  });

  testWidgets('a lone decimal separator is rejected by the validator', (
    WidgetTester tester,
  ) async {
    await _pumpAddMed(tester);

    await tester.enterText(_fieldWithLabel('Name'), 'Aspirine');
    await tester.enterText(_fieldWithLabel('Dose'), '.');
    await tester.pump();

    final FormState form = tester.state<FormState>(find.byType(Form));
    expect(form.validate(), isFalse);

    await tester.pump();
    expect(find.text('Please enter a dose'), findsOneWidget);
  });

  testWidgets('color picker button spans the form on wide screens', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await _pumpAddMed(tester);

    final Finder colorButton = find.byType(OutlinedButton);
    expect(colorButton, findsOneWidget);
    expect(tester.getSize(colorButton).width, closeTo(600, 0.01));
    expect(find.text('Color'), findsOneWidget);
    expect(find.text('Default (theme)'), findsOneWidget);
  });

  testWidgets('color picker opens from the labeled button and can be closed', (
    WidgetTester tester,
  ) async {
    await _pumpAddMed(tester);

    await tester.tap(find.byTooltip('Choose a color'));
    await tester.pumpAndSettle();

    expect(find.byType(ColorPicker), findsOneWidget);
    expect(find.text('Color'), findsNWidgets(2));

    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(ColorPicker), findsNothing);
  });

  testWidgets('edit mode pre-fills name, dose, notes and unit', (
    WidgetTester tester,
  ) async {
    await _pumpEditMed(
      tester,
      Medication(
        'Aspirine',
        2.5,
        Unit.mg,
        'after meals',
        'uid-1',
        id: 1,
        orderInt: 3,
        favorite: true,
      ),
    );

    expect(_fieldText(tester, _fieldWithLabel('Name')), 'Aspirine');
    expect(_fieldText(tester, _fieldWithLabel('Dose')), '2.5');
    expect(_fieldText(tester, _fieldWithLabel('Notes')), 'after meals');
    expect(find.text('mg'), findsWidgets);
  });

  testWidgets('add mode shows the add title', (
    WidgetTester tester,
  ) async {
    await _pumpAddMed(tester);
    expect(find.text('Add medication'), findsOneWidget);
  });

  testWidgets('edit mode shows the edit title', (
    WidgetTester tester,
  ) async {
    await _pumpEditMed(
      tester,
      Medication('Aspirine', 2.5, Unit.mg, '/', 'uid-1', id: 1),
    );
    expect(find.text('Edit medication'), findsOneWidget);
  });

  testWidgets('edit mode pre-initializes the color from the medication', (
    WidgetTester tester,
  ) async {
    await _pumpEditMed(
      tester,
      Medication(
        'Aspirine',
        2.5,
        Unit.mg,
        '/',
        'uid-1',
        id: 1,
        color: 0xFF123456,
      ),
    );

    expect(find.text('Default (theme)'), findsNothing);
    expect(find.text('#123456'), findsOneWidget);
  });

  testWidgets('edit mode keeps a picked colour through the dialog and persists it', (
    WidgetTester tester,
  ) async {
    _mockPathProvider();

    final Medication inserted = await MedRepository.insert(
      Medication(
        'Aspirine',
        2.5,
        Unit.mg,
        '/',
        'uid-color',
        color: 0xFF123456,
        orderInt: 0,
      ),
    );

    await _pumpEditMed(tester, inserted);

    final AddMedPageState page = tester.state<AddMedPageState>(
      find.byType(AddMedPage),
    );

    // Open the colour picker, then pick a new colour the way the widget's
    // onColorChanged callback does.
    await tester.tap(find.byTooltip('Choose a color'));
    await tester.pumpAndSettle();
    // setState is protected; assign the picked colour directly, exactly
    // what the picker's onColorChanged callback stores.
    page.color = const Color(0xFFAABBCC);
    await tester.pumpAndSettle();

    // Confirm the dialog: closing it used to re-run didChangeDependencies,
    // which reset the picked colour back to the stored one.
    await tester.tap(find.widgetWithText(FilledButton, 'Submit').last);
    await tester.pumpAndSettle();
    expect(page.color, const Color(0xFFAABBCC));

    await tester.tap(find.widgetWithText(FilledButton, 'Submit').first);
    await tester.pumpAndSettle();

    final Medication? updated = await MedRepository.byUid('uid-color');
    expect(updated!.color, 0xFFAABBCC);
  });

  testWidgets('edit mode updates the medication in the database', (
    WidgetTester tester,
  ) async {
    _mockPathProvider();

    final Medication inserted = await MedRepository.insert(
      Medication(
        'Aspirine',
        2.5,
        Unit.mg,
        'after meals',
        'uid-edit',
        color: 0xFF123456,
        orderInt: 7,
      ),
    );

    await _pumpEditMed(
      tester,
      inserted.copyWith(favorite: true),
    );

    await tester.enterText(_fieldWithLabel('Name'), 'Ibuprofene');
    await tester.enterText(_fieldWithLabel('Dose'), '500');
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'Submit'));
    await tester.pumpAndSettle();

    final Medication? updated = await MedRepository.byUid('uid-edit');
    expect(updated, isNotNull);
    expect(updated!.name, 'Ibuprofene');
    expect(updated.dose, 500);
    expect(updated.unit, Unit.mg);
    expect(updated.notes, 'after meals');
    // Persistence-only fields are preserved by the update.
    expect(updated.uid, 'uid-edit');
    expect(updated.id, inserted.id);
    expect(updated.orderInt, 7);
    expect(updated.active, isTrue);
  });
}

import 'package:easy_localization/easy_localization.dart';
import 'package:flex_color_picker/flex_color_picker.dart' show ColorPicker;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:take_your_meds/common/theme/theme.dart';
import 'package:take_your_meds/pages/add_med.dart';

/// In-memory translations for the add-medication form.
class _FixtureAssetLoader extends AssetLoader {
  const _FixtureAssetLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return const <String, dynamic>{
      'add_med': 'Add medication',
      'name': 'name',
      'dose': 'dose',
      'unit': 'unit',
      'notes': 'notes',
      'mg': 'mg',
      'g': 'g',
      'ml': 'ml',
      'cl': 'cl',
      'l': 'l',
      'drops': 'drops',
      'occur.': 'occur.',
      'color': 'Color',
      'default_color': 'Default (theme)',
      'choose_color': 'Choose a color',
      'submit': 'Submit',
      'cancel': 'Cancel',
      'enter_field': 'Please enter {}',
    };
  }
}

Future<void> _pumpAddMed(WidgetTester tester) async {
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

void main() {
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
    expect(find.text('Please enter dose'), findsOneWidget);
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
}

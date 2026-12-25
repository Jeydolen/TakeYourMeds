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

void main() {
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

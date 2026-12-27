// Basic smoke test for the export dialog (the main UI entry point that does
// not require a database or plugin setup to build).
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:take_your_meds/common/enums/supported_formats.dart';
import 'package:take_your_meds/widgets/cancel_button.dart';
import 'package:take_your_meds/widgets/export_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // EasyLocalization persists the chosen locale through shared_preferences.
    SharedPreferences.setMockInitialValues({});
    // The rootBundle asset cache leaks an unresolved future across tests under
    // fake-async (every test after the first would hang on Localizations), so
    // evict the translation asset to force a fresh load within this test.
    rootBundle.evict('assets/translations/en.json');
  });

  testWidgets('ExportDialog renders title, cancel and format buttons', (
    WidgetTester tester,
  ) async {
    await EasyLocalization.ensureInitialized();

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const <Locale>[Locale('en')],
        path: 'assets/translations',
        // The delegate (which loads the translations) is only requested when
        // wired into MaterialApp.
        child: Builder(
          builder: (context) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            home: ExportDialog(doShare: false, changeMoodExport: () {}),
          ),
        ),
      ),
    );
    // Let the asynchronous translations load.
    await tester.pumpAndSettle();

    // Localized title.
    expect(find.text('Export summary'), findsOneWidget);

    // Interpolated content ("export" since doShare is false).
    expect(
      find.text(
        'Please, select a format to export your data otherwise press cancel.',
      ),
      findsOneWidget,
    );

    // One cancel button...
    expect(find.byType(CancelButton), findsOneWidget);

    // ...and one button per export format.
    expect(
      find.byType(FilledButton),
      findsNWidgets(SupportedFormats.values.length),
    );
  });
}

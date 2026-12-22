// Basic smoke test for the export dialog (the main UI entry point that does
// not require a database or plugin setup to build).
import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:take_your_meds/common/enums/supported_formats.dart';
import 'package:take_your_meds/widgets/cancel_button.dart';
import 'package:take_your_meds/widgets/export_dialog.dart';

/// In-memory translations for the test environment: rootBundle assets are
/// not available in widget tests, and these fixtures mirror the few keys
/// used by [ExportDialog] (from assets/translations/en.json).
class _FixtureAssetLoader extends AssetLoader {
  const _FixtureAssetLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return const <String, dynamic>{
      'export_summary': 'Export summary',
      'select_format':
          'Please, select a format to {} your data otherwise press cancel.',
      'summary_contains_mood': 'Add mood to summary',
      'cancel': 'Cancel',
      'share': 'share',
      'export': 'export',
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // EasyLocalization persists the chosen locale through shared_preferences.
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('ExportDialog renders title, cancel and format buttons', (
    WidgetTester tester,
  ) async {
    await EasyLocalization.ensureInitialized();

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('fr'), Locale('en')],
        path: 'assets/translations',
        assetLoader: const _FixtureAssetLoader(),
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
      find.byType(ElevatedButton),
      findsNWidgets(SupportedFormats.values.length),
    );
  });
}
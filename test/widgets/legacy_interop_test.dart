// Regression test for the `package:material_ui` migration interop.
//
// `table_calendar` still renders from legacy `package:flutter/material.dart`.
// Under a fully migrated MaterialApp its InkWell header buttons fail with
// "No Material widget found." because (1) they look the legacy Theme up via
// exact-type lookup and (2) their ink needs a legacy-typed Material ancestor,
// which material_ui's own Scaffold does not provide. This test mirrors the
// app arrangement — `MaterialApp.builder` with `MaterialUiCompatibilityBridge`
// plus `LegacyMaterialScope` around the calendar — and fails on any build-time
// exception otherwise.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

import 'package:take_your_meds/common/legacy_material_scope.dart';

void main() {
  testWidgets(
    'Legacy table_calendar renders inside the migrated app shell',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          // Same arrangement as main.dart: the official bridge supplies the
          // legacy Theme that table_calendar's header widgets resolve.
          builder: (BuildContext context, Widget? child) =>
              // ignore: deprecated_member_use
              MaterialUiCompatibilityBridge(child: child!),
          home: Scaffold(
            body: LegacyMaterialScope(
              child: TableCalendar(
                focusedDay: DateTime.now(),
                firstDay: DateTime.utc(2010, 12, 1),
                lastDay: DateTime.utc(2030, 12, 1),
              ),
            ),
          ),
        ),
      );

      // pumpAndSettle fails the test on any pending build-time exception.
      await tester.pumpAndSettle();

      expect(find.byType(TableCalendar), findsOneWidget);
    },
  );

  testWidgets(
    'Legacy flutter_colorpicker renders inside a migrated dialog',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (BuildContext context, Widget? child) =>
              // ignore: deprecated_member_use
              MaterialUiCompatibilityBridge(child: child!),
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => AlertDialog(
                    content: LegacyMaterialScope(
                      child: ColorPicker(
                        enableAlpha: false,
                        pickerColor: Colors.blue,
                        onColorChanged: (_) {},
                      ),
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.byType(ColorPicker), findsOneWidget);
    },
  );
}
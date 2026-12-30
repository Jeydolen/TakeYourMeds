// Regression test for the `package:material_ui` migration.
//
// The calendar and the color picker used to render from legacy
// `package:flutter/material.dart`, which required a legacy-typed Theme
// bridge and a material scope around them (the old MaterialUiCompatibility
// Bridge / LegacyMaterialScope arrangement, now removed). Both packages are
// now built directly on material_ui and must render inside a plain migrated
// MaterialApp; these tests fail on any build-time exception otherwise.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flex_color_picker/flex_color_picker.dart';

void main() {
  testWidgets('Material-native calendar renders without a legacy bridge', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              height: 400,
              child: CalendarCarousel<int>(
                focusedDate: DateTime.now(),
                firstDate: DateTime.utc(2010, 12, 1),
                lastDate: DateTime.utc(2030, 12, 1),
              ),
            ),
          ),
        ),
      ),
    );

    // pumpAndSettle fails the test on any pending build-time exception.
    await tester.pumpAndSettle();

    expect(find.byType(CalendarCarousel<int>), findsOneWidget);
  });

  testWidgets('Material-native color picker renders in a dialog', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  content: SingleChildScrollView(
                    child: ColorPicker(
                      color: Colors.red,
                      onColorChanged: (_) {},
                    ),
                  ),
                ),
              ),
              child: const Text('Open picker'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();

    expect(find.byType(ColorPicker), findsOneWidget);
  });
}

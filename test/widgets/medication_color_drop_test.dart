import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/theme/theme.dart';
import 'package:take_your_meds/common/utils.dart';
import 'package:take_your_meds/widgets/day_events_list.dart';
import 'package:take_your_meds/widgets/medication_color_drop.dart';

void main() {
  testWidgets('summary rows show the saved medication colour as a drop', (
    WidgetTester tester,
  ) async {
    const int savedColor = 0xFFC62828;
    final Medication med = Medication(
      'Med A',
      500,
      Unit.mg,
      '/',
      'uid-1',
      color: savedColor,
    );
    final MedEvent event = MedEvent(med, 1, DateTime.now(), 'reason');

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(lightColorScheme),
        home: Scaffold(
          body: DayEventsList(
            events: <MedEvent>[event],
            onShowEvent: (_) {},
            onRemoveEvent: (_) {},
          ),
        ),
      ),
    );

    final Icon drop = tester.widget<Icon>(
      find.byIcon(Icons.water_drop_rounded),
    );
    expect(drop.color, const Color(savedColor));
    expect(find.byType(MedicationColorDrop), findsOneWidget);
  });

  testWidgets('drop falls back to the primary colour when unset', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(lightColorScheme),
        home: const Scaffold(body: MedicationColorDrop()),
      ),
    );

    final Icon drop = tester.widget<Icon>(
      find.byIcon(Icons.water_drop_rounded),
    );
    expect(drop.color, lightColorScheme.primary);
  });

  testWidgets('medication dropdown items show the saved colour as a drop', (
    WidgetTester tester,
  ) async {
    const int savedColor = 0xFFC62828;
    final Medication med = Medication(
      'Med A',
      500,
      Unit.mg,
      '/',
      'uid-1',
      color: savedColor,
    );

    final List<DropdownMenuItem<String>> items = generateDropdownItems(
      <Medication>[med],
    );

    expect(items, hasLength(1));
    expect(items.single.value, 'uid-1');

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(lightColorScheme),
        home: Scaffold(body: items.single.child),
      ),
    );

    expect(find.text('Med A'), findsOneWidget);
    final MedicationColorDrop drop = tester.widget<MedicationColorDrop>(
      find.byType(MedicationColorDrop),
    );
    expect(drop.color, savedColor);
  });
}

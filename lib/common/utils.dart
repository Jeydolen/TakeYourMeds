import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/widgets/medication_color_drop.dart';

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}

List<DropdownMenuItem<String>> generateDropdownItems(
  List<Medication> medications,
) => medications
    .map(
      (element) => DropdownMenuItem<String>(
        value: element.uid,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            MedicationColorDrop(color: element.color),
            const SizedBox(width: 8),
            Flexible(
              child: Text(element.name, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    )
    .toList();

bool isSameDay(DateTime a, DateTime b) {
  DateFormat dayPrecise = DateFormat.yMd();
  return dayPrecise.format(a) == dayPrecise.format(b);
}

bool isSameMonth(DateTime a, DateTime b) {
  DateFormat monthPrecise = DateFormat.yM();
  return monthPrecise.format(a) == monthPrecise.format(b);
}

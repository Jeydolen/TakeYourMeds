import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/event_date_range.dart';
import 'package:take_your_meds/common/enums/month.dart';
import 'package:take_your_meds/common/utils.dart';

class GraphDropdown extends StatelessWidget {
  const GraphDropdown({
    super.key,
    required this.range,
    required this.selectedYear,
    required this.selectedMonth,
    required this.updateTime,
  });

  /// The span of stored event dates (SQL MIN/MAX), or null while nothing
  /// dated is stored — the dropdown hides itself then, as before.
  final EventDateRange? range;

  /// Current selection owned by the graphs page, so the selectors always
  /// display the same year/month the chart query is built from.
  final int selectedYear;
  final Month selectedMonth;
  final Function(int year, Month month) updateTime;

  /// Years to offer, recomputed from the stored date span so a new/removed
  /// year updates the menu when the range stream re-emits.
  List<int> _availableYears() {
    final DateTime now = DateTime.now();
    final EventDateRange? storedRange = range;
    if (storedRange == null) {
      return <int>[now.year];
    }

    // Span both sides of "now" so the current year is always offered.
    final int firstYear = storedRange.oldest.year < now.year
        ? storedRange.oldest.year
        : now.year;
    final int finalYear = storedRange.newest.year > now.year
        ? storedRange.newest.year
        : now.year;
    return <int>[for (int year = firstYear; year <= finalYear; year++) year];
  }

  @override
  Widget build(BuildContext context) {
    if (range == null) {
      return const SizedBox();
    }

    final List<int> years = _availableYears();

    return Row(
      children: [
        Expanded(
          child: DropdownMenu<int>(
            initialSelection: selectedYear,
            expandedInsets: EdgeInsets.zero,
            label: Text("year".tr()),
            dropdownMenuEntries: years
                .map(
                  (year) => DropdownMenuEntry<int>(
                    value: year,
                    label: year.toString(),
                  ),
                )
                .toList(),
            onSelected: (int? year) {
              if (year != null) {
                updateTime(year, selectedMonth);
              }
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: DropdownMenu<Month>(
            initialSelection: selectedMonth,
            expandedInsets: EdgeInsets.zero,
            label: Text("month".tr().capitalize()),
            dropdownMenuEntries: Month.values
                .map(
                  (month) => DropdownMenuEntry<Month>(
                    value: month,
                    label: month.string.tr().capitalize(),
                  ),
                )
                .toList(),
            onSelected: (Month? month) {
              if (month != null) {
                updateTime(selectedYear, month);
              }
            },
          ),
        ),
      ],
    );
  }
}

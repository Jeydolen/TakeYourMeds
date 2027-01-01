import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/event_date_range.dart';
import 'package:take_your_meds/common/enums/month.dart';
import 'package:take_your_meds/common/utils.dart';

class GraphDropdown extends StatefulWidget {
  const GraphDropdown({
    super.key,
    required this.range,
    required this.update,
    required this.updateTime,
  });

  /// The span of stored event dates (SQL MIN/MAX), or null while nothing
  /// dated is stored — the dropdown hides itself then, as before.
  final EventDateRange? range;
  final Function update;
  final Function updateTime;

  @override
  State<StatefulWidget> createState() => GraphDropdownState();
}

class GraphDropdownState extends State<GraphDropdown> {
  late int selectedYear;
  late Month selectedMonth;

  @override
  void initState() {
    super.initState();

    final DateTime now = DateTime.now();
    selectedYear = now.year;
    selectedMonth = Month.values[now.month - 1];
  }

  /// Years to offer, recomputed from the stored date span so a new/removed
  /// year updates the menu when the range stream re-emits.
  List<int> _availableYears() {
    final DateTime now = DateTime.now();
    final EventDateRange? range = widget.range;
    if (range == null) {
      return <int>[now.year];
    }

    // Span both sides of "now" so the current year is always offered.
    final int firstYear = range.oldest.year < now.year
        ? range.oldest.year
        : now.year;
    final int finalYear = range.newest.year > now.year
        ? range.newest.year
        : now.year;
    return <int>[for (int year = firstYear; year <= finalYear; year++) year];
  }

  void changeMonth(Month month) {
    setState(() {
      selectedMonth = month;
    });

    widget.updateTime(selectedYear, selectedMonth);
    widget.update(month: month);
  }

  void changeYear(int year) {
    setState(() {
      selectedYear = year;
    });

    widget.updateTime(selectedYear, selectedMonth);
    widget.update(year: year);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.range == null) {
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
                changeYear(year);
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
                changeMonth(month);
              }
            },
          ),
        ),
      ],
    );
  }
}

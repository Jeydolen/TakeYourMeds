import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/enums/month.dart';
import 'package:take_your_meds/common/utils.dart';

class GraphDropdown extends StatefulWidget {
  const GraphDropdown({
    super.key,
    required this.events,
    required this.update,
    required this.updateTime,
  });

  final List<MedEvent> events;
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

  /// Years to offer, recomputed from the latest events so a new/removed year
  /// updates the menu when the events stream re-emits.
  List<int> _availableYears() {
    final DateTime now = DateTime.now();
    if (widget.events.isEmpty) {
      return <int>[now.year];
    }

    // events are sorted by date by the parent page
    final DateTime firstDate = widget.events[0].datetime;
    final int lastYear = widget.events[widget.events.length - 1].datetime.year;
    final int firstYear = firstDate.year < now.year ? firstDate.year : now.year;
    final int finalYear = lastYear > now.year ? lastYear : now.year;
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
    if (widget.events.isEmpty) {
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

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
  late List<int> years;

  @override
  void initState() {
    super.initState();

    final DateTime now = DateTime.now();
    selectedYear = now.year;
    selectedMonth = Month.values[now.month - 1];

    if (widget.events.isEmpty) {
      years = <int>[now.year];
      return;
    }

    // medEvents are sorted by date in getMedEvents()
    final DateTime firstDate = widget.events[0].datetime;
    final int lastYear = widget.events[widget.events.length - 1].datetime.year;
    final int firstYear = firstDate.year < now.year ? firstDate.year : now.year;
    final int finalYear = lastYear > now.year ? lastYear : now.year;
    years = <int>[for (int year = firstYear; year <= finalYear; year++) year];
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

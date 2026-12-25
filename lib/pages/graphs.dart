import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:take_your_meds/common/enums/month.dart';

import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/graph_dropdown.dart';

class GraphsPage extends StatefulWidget {
  const GraphsPage({super.key});

  @override
  State<StatefulWidget> createState() => GraphsPageState();
}

class GraphsPageState extends State<GraphsPage> {
  static const List<Color> _lightChartPalette = <Color>[
    Color(0xFF1565C0),
    Color(0xFFC62828),
    Color(0xFF2E7D32),
    Color(0xFFEF6C00),
    Color(0xFF6A1B9A),
    Color(0xFF00838F),
    Color(0xFFAD1457),
    Color(0xFF5D4037),
    Color(0xFF455A64),
    Color(0xFF827717),
  ];

  static const List<Color> _darkChartPalette = <Color>[
    Color(0xFF90CAF9),
    Color(0xFFEF9A9A),
    Color(0xFFA5D6A7),
    Color(0xFFFFCC80),
    Color(0xFFCE93D8),
    Color(0xFF80DEEA),
    Color(0xFFF48FB1),
    Color(0xFFBCAAA4),
    Color(0xFFB0BEC5),
    Color(0xFFE6EE9C),
  ];

  Widget chart = const Center(child: CircularProgressIndicator());
  Widget legend = const SizedBox();
  Widget dropdowns = const SizedBox();
  int selectedYear = DateTime.now().year;
  Month selectedMonth = Month.values[DateTime.now().month - 1];
  List<MedEvent>? medEvents;
  List<List<MedEvent>>? filteredEvents;
  List<Medication> filteredMeds = [];

  @override
  void initState() {
    super.initState();

    getMedEvents();
    buildPage();
  }

  Future<void> getMedEvents() async {
    DateTime monthStart = DateTime(selectedYear, selectedMonth.integer);
    DateTime monthEnd = DateTime(selectedYear, selectedMonth.integer + 1);

    List<MedEvent> events = await EventRepository.forMonth(
      monthStart,
      monthEnd,
    );
    // Sorting by date
    events.sort((a, b) => a.datetime.compareTo(b.datetime));

    if (!mounted) {
      return;
    }

    setState(() {
      medEvents = events;
    });
  }

  List<List<MedEvent>> mergeEvents(List<MedEvent> events) {
    if (events.isEmpty) {
      return [];
    }

    Map<int, List?> daysToEventLength = {};
    for (var event in events) {
      int day = event.datetime.day;
      List? days = daysToEventLength[day];

      if (days == null) {
        daysToEventLength[day] = [];
        daysToEventLength[day]!.add(events.indexOf(event));
      } else {
        days.add(events.indexOf(event));
      }
    }

    List<List<MedEvent>> filteredEvents = [];
    for (MapEntry entry in daysToEventLength.entries) {
      List? indexes = entry.value;

      if (indexes == null || indexes.isEmpty) {
        continue;
      }

      List<MedEvent> eventsInDay = [];
      for (int index in indexes) {
        MedEvent event = events[index];

        int i = eventsInDay.indexWhere((el) => el.uid == event.uid);

        if (i == -1) {
          eventsInDay.add(event);
        } else {
          int previousQty = eventsInDay[i].quantity;
          eventsInDay[i] = MedEvent(
            event.medication,
            previousQty + event.quantity,
            event.datetime,
            event.reason,
          );
        }
      }
      filteredEvents.add(eventsInDay);
    }

    return filteredEvents;
  }

  void filterMed(Medication med) {
    filterEvents(med: med);
  }

  void filterEvents({int? year, Month? month, Medication? med}) async {
    await getMedEvents();

    List<List<MedEvent>> mergedEvents = mergeEvents(medEvents ?? []);
    if (med != null) {
      int index = filteredMeds.indexWhere((el) => el.uid == med.uid);

      // Med not already disabled
      if (index == -1) {
        filteredMeds.add(med);
      } else {
        filteredMeds.removeAt(index);
      }

      for (List<MedEvent> eventsInDay in mergedEvents) {
        for (Medication filterMed in filteredMeds) {
          eventsInDay.removeWhere((el) => el.medication.uid == filterMed.uid);
        }
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      filteredEvents = mergedEvents;
    });
    buildChart();
  }

  void updateTime(int year, Month month) {
    setState(() {
      selectedYear = year;
      selectedMonth = month;
    });
  }

  void buildPage() async {
    if (medEvents == null) {
      await getMedEvents();
    }

    if (!mounted) {
      return;
    }

    setState(() {
      dropdowns = GraphDropdown(
        events: medEvents ??= [],
        update: filterEvents,
        updateTime: updateTime,
      );
    });

    filterEvents();
  }

  ({Map<String, Color> colors, Widget legend}) buildLegend() {
    final ThemeData theme = Theme.of(context);
    final List<Color> palette = theme.brightness == Brightness.dark
        ? _darkChartPalette
        : _lightChartPalette;
    final List<Medication> meds = [];
    final Map<String, Color> medsToColor = {};

    for (MedEvent event in medEvents ?? []) {
      final DateTime eventTime = event.datetime;
      final Medication eventMed = event.medication;

      // Taking only meds for selected month
      if (eventTime.year == selectedYear &&
          eventTime.month == selectedMonth.integer &&
          !medsToColor.containsKey(eventMed.uid)) {
        meds.add(eventMed);
        medsToColor[eventMed.uid] = palette[(meds.length - 1) % palette.length];
      }
    }

    final List<Widget> legendEls = [];
    for (final Medication med in meds) {
      final bool active = !filteredMeds.any((el) => el.uid == med.uid);
      final Color color = medsToColor[med.uid]!;
      legendEls.add(
        FilterChip(
          selected: active,
          onSelected: (_) => filterMed(med),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.all(Radius.circular(4)),
                ),
              ),
              const SizedBox(width: 6),
              Text(med.name),
            ],
          ),
        ),
      );
    }

    return (
      colors: medsToColor,
      legend: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: legendEls,
      ),
    );
  }

  void buildChart() {
    if (!mounted) {
      return;
    }

    final ({Map<String, Color> colors, Widget legend}) legendData =
        buildLegend();
    final List<List<MedEvent>> events = (filteredEvents ?? [])
        .where((dayEvents) => dayEvents.isNotEmpty)
        .toList();

    if (events.isEmpty) {
      setState(() {
        legend = legendData.legend;
        chart = Center(child: Text("nothing_show".tr()));
      });
      return;
    }

    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final DateFormat dayPrecise = DateFormat.Md();
    final List<String> dates = [];
    final List<BarChartGroupData> barGroups = [];

    for (int i = 0; i < events.length; i++) {
      final List<MedEvent> eventsInDay = events[i];
      dates.add(dayPrecise.format(eventsInDay[0].datetime));
      final List<BarChartRodData> barRods = [];
      for (MedEvent event in eventsInDay) {
        barRods.add(
          BarChartRodData(
            toY: event.quantity.toDouble(),
            color: legendData.colors[event.medication.uid],
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        );
      }

      barGroups.add(BarChartGroupData(x: i, barRods: barRods));
    }

    final TextStyle? axisStyle = textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
    );

    final BarChart barChart = BarChart(
      BarChartData(
        barGroups: barGroups,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                if (dates.length - 1 < value.toInt()) {
                  return const SizedBox();
                }
                return Text(dates[value.toInt()], style: axisStyle);
              },
            ),
          ),
          leftTitles: AxisTitles(
            axisNameWidget: Text(
              "quantity".tr(),
              style: textTheme.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (value, meta) {
                return Text(meta.formattedValue, style: axisStyle);
              },
            ),
          ),
        ),
      ),
    );

    setState(() {
      legend = legendData.legend;
      chart = barChart;
    });
  }

  @override
  Widget build(BuildContext context) {
    final double chartHeight = (MediaQuery.sizeOf(context).height * .45).clamp(
      240.0,
      420.0,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "data_for".tr(
            args: [
              DateFormat.yM().format(
                DateTime(selectedYear, selectedMonth.integer),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: legend,
          ),
          SizedBox(
            height: chartHeight,
            child: Padding(
              padding: const EdgeInsets.only(right: 8, top: 16, bottom: 8),
              child: chart,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: dropdowns,
          ),
        ],
      ),
    );
  }
}

import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:take_your_meds/common/enums/month.dart';

import 'package:take_your_meds/common/event_date_range.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/data/providers.dart';
import 'package:take_your_meds/widgets/graph_dropdown.dart';

class GraphsPage extends ConsumerStatefulWidget {
  const GraphsPage({super.key});

  @override
  ConsumerState<GraphsPage> createState() => GraphsPageState();
}

class GraphsPageState extends ConsumerState<GraphsPage> {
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

  int selectedYear = DateTime.now().year;
  Month selectedMonth = Month.values[DateTime.now().month - 1];
  final List<Medication> filteredMeds = <Medication>[];

  /// Events of the selected month, fetched through a window query so the
  /// history size never leaks into this page (and arrive pre-sorted from
  /// SQL). The provider already scopes the query to the month; the year/month
  /// check below only guards the window's inclusive upper bound (an event
  /// stored at exactly midnight of the next month's first day).
  List<MedEvent> _eventsForSelectedMonth(List<MedEvent> events) {
    return events
        .where(
          (MedEvent event) =>
              event.datetime.year == selectedYear &&
              event.datetime.month == selectedMonth.integer,
        )
        .toList();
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

  void filterEvents({int? year, Month? month, Medication? med}) {
    // Year/month changes only move the local selection (see updateTime); the
    // chart is derived from the windowed events stream on the next build.
    if (med == null) {
      return;
    }

    setState(() {
      final int index = filteredMeds.indexWhere((el) => el.uid == med.uid);

      // Med not already disabled
      if (index == -1) {
        filteredMeds.add(med);
      } else {
        filteredMeds.removeAt(index);
      }
    });
  }

  void updateTime(int year, Month month) {
    setState(() {
      selectedYear = year;
      selectedMonth = month;
    });
  }

  ({Map<String, Color> colors, Widget legend}) buildLegend(
    BuildContext context,
    List<MedEvent> monthEvents,
  ) {
    final ThemeData theme = Theme.of(context);
    final List<Color> palette = theme.brightness == Brightness.dark
        ? _darkChartPalette
        : _lightChartPalette;
    final List<Medication> meds = [];
    final Map<String, Color> medsToColor = {};

    for (MedEvent event in monthEvents) {
      final Medication eventMed = event.medication;

      if (!medsToColor.containsKey(eventMed.uid)) {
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

  Widget buildChart(
    BuildContext context,
    List<List<MedEvent>> events,
    Map<String, Color> colorsByUid,
  ) {
    if (events.isEmpty) {
      return Center(child: Text("nothing_show".tr()));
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
            color: colorsByUid[event.medication.uid],
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        );
      }

      barGroups.add(BarChartGroupData(x: i, barRods: barRods));
    }

    final TextStyle? axisStyle = textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
    );

    return BarChart(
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
  }

  Widget _buildBody(BuildContext context) {
    final double chartHeight = (MediaQuery.sizeOf(context).height * .45).clamp(
      240.0,
      420.0,
    );
    // Window covering the selected month: from its first midnight up to the
    // next month's first midnight (inclusive). The window is the family key
    // of eventsWindowProvider, so changing month/year disposes the previous
    // window and queries only the new one — the chart cost follows the
    // selected month, not the whole event history.
    final DateTime monthStart = DateTime(selectedYear, selectedMonth.integer);
    final AsyncValue<List<MedEvent>> asyncEvents = ref.watch(
      eventsWindowProvider((
        monthStart,
        DateTime(monthStart.year, monthStart.month + 1),
      )),
    );
    // Stored date span for the year/month dropdown, computed in SQL without
    // loading the events (see EventRepository.watchDateRange).
    final AsyncValue<EventDateRange?> asyncRange = ref.watch(
      eventDateRangeProvider,
    );

    if (asyncEvents.isLoading && !asyncEvents.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    if (asyncEvents.hasError && !asyncEvents.hasValue) {
      return Center(child: Text('${asyncEvents.error}'));
    }

    final List<MedEvent> monthEvents = _eventsForSelectedMonth(
      asyncEvents.value ?? const <MedEvent>[],
    );
    final ({Map<String, Color> colors, Widget legend}) legendData = buildLegend(
      context,
      monthEvents,
    );

    final List<List<MedEvent>> mergedEvents = mergeEvents(monthEvents);
    if (filteredMeds.isNotEmpty) {
      for (final List<MedEvent> eventsInDay in mergedEvents) {
        eventsInDay.removeWhere(
          (el) => filteredMeds.any((med) => med.uid == el.medication.uid),
        );
      }
    }
    final List<List<MedEvent>> daysEvents = mergedEvents
        .where((dayEvents) => dayEvents.isNotEmpty)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: legendData.legend,
        ),
        SizedBox(
          height: chartHeight,
          child: Padding(
            padding: const EdgeInsets.only(right: 8, top: 16, bottom: 8),
            child: buildChart(context, daysEvents, legendData.colors),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: GraphDropdown(
            // Passing the stored date span keeps the month/year selectors
            // available even when the selected month has no events yet.
            range: asyncRange.value,
            update: filterEvents,
            updateTime: updateTime,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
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
      body: _buildBody(context),
    );
  }
}

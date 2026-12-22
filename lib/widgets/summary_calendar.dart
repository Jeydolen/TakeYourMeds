import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/utils.dart';
import 'package:take_your_meds/widgets/cancel_button.dart';
import 'package:take_your_meds/pages/summary_presentation.dart';

class SummaryCalendar extends StatefulWidget {
  const SummaryCalendar({
    super.key,
    required this.medEvents,
    required this.removeEvent,
  });
  final List<MedEvent> medEvents;

  /// Called after a successful edit (`previousEvent != null`) or delete
  /// (`previousEvent == null`). Persisting the change is up to the page.
  final void Function(MedEvent event, MedEvent? previousEvent) removeEvent;

  @override
  State<StatefulWidget> createState() => SummaryCalendarState();
}

class SummaryCalendarState extends State<SummaryCalendar> {
  DateTime? _selectedDay;
  DateTime _focusedDay = DateTime.now();
  CalendarView _calendarView = CalendarView.month;

  late List<MedEvent> medEvents;
  late final ValueNotifier<List<MedEvent>> _selectedEvents;

  List<MedEvent> _getEventsForDay(DateTime day) {
    List<MedEvent> eventsForDay = [];

    for (var event in medEvents) {
      DateTime date = event.datetime;
      if (isSameDay(date, day)) {
        eventsForDay.add(event);
      }
    }
    return eventsForDay;
  }

  /// Number of week rows [month] occupies in a Monday-first grid, including
  /// the days of neighboring months shown around it.
  int _weeksInMonth(DateTime month) {
    final first = DateTime(month.year, month.month);
    // Leading cells before the first Monday column (Dart weekday: Mon = 1).
    final offset = (first.weekday - DateTime.monday + 7) % 7;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    return ((offset + daysInMonth) / DateTime.daysPerWeek).ceil();
  }

  void _onDateSelected(DateTime selectedDay, List<MedEvent> events) {
    final DateTime? previous = _selectedDay;
    if (previous == null || !isSameDay(previous, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = selectedDay;
      });

      List<MedEvent> sorted = [...events];
      sorted.sort(((b, a) => a.datetime.compareTo(b.datetime)));
      _selectedEvents.value = sorted;
    }
  }

  Future<MedEvent?> showEvent(MedEvent value) async {
    MedEvent? result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SummaryPresentationPage(event: value)),
    );

    if (result != null) {
      // Replacing old value with new event
      medEvents[medEvents.indexOf(value)] = result;

      // Update
      _selectedEvents.value = _getEventsForDay(_selectedDay!);

      // Saving new list
      widget.removeEvent(result, value);
    }

    return result;
  }

  Future<bool?> removeEvent(MedEvent event) async {
    AlertDialog dialog = AlertDialog(
      title: const Text("del_event_title").tr(),
      content: const Text("del_event").tr(
        args: [
          event.quantity.toString(),
          event.medication.dose.toString(),
          event.medication.name,
          DateFormat.yMMMEd().add_Hm().format(event.datetime),
        ],
      ),
      actions: [
        const CancelButton(),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.black,
          ),
          child: const Text("delete").tr(),
        ),
      ],
    );

    // Show confirmation dialog
    bool? doRemove = await showDialog<bool>(
      context: context,
      builder: (_) => dialog,
    );

    if (doRemove == true) {
      // Removing event from list
      medEvents.remove(event);

      // Telling listener to update
      _selectedEvents.value = _getEventsForDay(_selectedDay!);

      // Saving new list
      widget.removeEvent(event, null);
    }

    return doRemove;
  }

  void showSummaryForDay() {
    Navigator.pushNamed(
      context,
      "/expanded_summary",
      arguments: {
        "day": _focusedDay,
        "show_event": showEvent,
        "remove_event": removeEvent,
        "get_events_for_day": _getEventsForDay,
      },
    );
  }

  @override
  void initState() {
    super.initState();
    medEvents = widget.medEvents;
    _selectedDay = _focusedDay;
    _selectedEvents = ValueNotifier(_getEventsForDay(_selectedDay!));
  }

  @override
  void dispose() {
    _selectedEvents.dispose();
    super.dispose();
  }

  void _toggleView() {
    setState(() {
      _calendarView = _calendarView == CalendarView.month
          ? CalendarView.week
          : CalendarView.month;
    });
  }

  /// Widest the calendar may grow: day cells stay around phone size instead
  /// of stretching square cells across a large (e.g. 27-inch) screen.
  static const double _maxCalendarWidth = 480;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        Container(
          color: Theme.of(context).canvasColor,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxCalendarWidth),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Days are square cells one seventh of the width wide; the
                  // calendar needs a bounded height, so budget the month
                  // header, weekday row and all week rows ourselves.
                  final cellSize = constraints.maxWidth / DateTime.daysPerWeek;
                  final rowCount = _calendarView == CalendarView.month
                      ? _weeksInMonth(_focusedDay)
                      : 1;
                  const double chromeHeight = 96;
                  final calendarHeight = chromeHeight + rowCount * cellSize;

                  return ConstrainedBox(
                    // Cap at a fraction of the window height so the calendar
                    // never takes over in landscape; scroll the rest.
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.55,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _toggleView,
                              style: TextButton.styleFrom(
                                foregroundColor: colors.primary,
                              ),
                              child: Text(
                                (_calendarView == CalendarView.month
                                        ? "week"
                                        : "month")
                                    .tr(),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: calendarHeight,
                            child: CalendarCarousel<MedEvent>(
                              view: _calendarView,
                              selectedDate: _selectedDay,
                              focusedDate: _focusedDay,
                              onDateSelected: _onDateSelected,
                              onPageChanged: (date) {
                                setState(() {
                                  _focusedDay = date;
                                });
                              },
                              eventsForDate: (day) => _getEventsForDay(day),
                              theme: CalendarCarouselThemeData(
                                today: CalendarDayStyle(
                                  backgroundColor: colors.primaryContainer,
                                ),
                                marker: CalendarMarkerStyle(
                                  color: colors.onSurface,
                                  selectedColor: colors.onSurface,
                                  maxVisible: 5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: TextButton(
            onPressed: showSummaryForDay,
            style: TextButton.styleFrom(
              backgroundColor: Theme.of(context).canvasColor,
            ),
            child: const Text("expand_summary").tr(),
          ),
        ),
        Expanded(
          child: ValueListenableBuilder<List<MedEvent>>(
            valueListenable: _selectedEvents,
            builder: (context, value, _) {
              List<Widget> events = [];

              for (var event in value) {
                events.add(
                  Container(
                    margin: const EdgeInsets.symmetric(
                      vertical: 4,
                      horizontal: 12,
                    ),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      tileColor: Theme.of(context).colorScheme.surface,
                      onTap: () => showEvent(event),
                      onLongPress: () => removeEvent(event),
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(event.medication.name),
                          Text(
                            '${event.quantity}x ${event.medication.dose} ${event.medication.unit}',
                          ),
                          Text(event.time),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return ListView(children: events);
            },
          ),
        ),
      ],
    );
  }
}

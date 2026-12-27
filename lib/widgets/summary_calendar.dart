import 'dart:math' as math;

import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/utils.dart';
import 'package:take_your_meds/widgets/cancel_button.dart';
import 'package:take_your_meds/widgets/day_events_list.dart';
import 'package:take_your_meds/widgets/delete_button.dart';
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

  /// Events grouped by day, rebuilt only when [medEvents] changes. Every day
  /// lookup (calendar cells, list refreshes) is then a constant-time map hit
  /// instead of scanning the whole event list again and again.
  late Map<DateTime, List<MedEvent>> _eventsByDay;

  DateTime _dayKey(DateTime date) => DateTime(date.year, date.month, date.day);

  void _rebuildEventsByDay() {
    _eventsByDay = <DateTime, List<MedEvent>>{};
    for (final event in medEvents) {
      (_eventsByDay[_dayKey(event.datetime)] ??= <MedEvent>[]).add(event);
    }
  }

  List<MedEvent> _getEventsForDay(DateTime day) =>
      _eventsByDay[_dayKey(day)] ?? const <MedEvent>[];

  /// Number of week rows [month] occupies in a Monday-first grid, including
  /// the days of neighboring months shown around it.
  int _weeksInMonth(DateTime month) {
    final first = DateTime(month.year, month.month);
    // Leading cells before the first Monday column (Dart weekday: Mon = 1).
    final offset = (first.weekday - DateTime.monday + 7) % 7;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    return ((offset + daysInMonth) / DateTime.daysPerWeek).ceil();
  }

  void _onPageChanged(DateTime pageAnchor) {
    final DateTime focused = DateTime(
      _focusedDay.year,
      _focusedDay.month,
      _focusedDay.day,
    );
    final DateTime start = DateTime(
      pageAnchor.year,
      pageAnchor.month,
      pageAnchor.day,
    );

    // Switching between month and week view reconfigures the calendar from
    // [_focusedDay] and then reports the anchor of the page it resolved. That
    // anchor (first of month / start of week) can be earlier than
    // [_focusedDay]; storing it makes the next view switch start from the
    // boundary date and drift backwards. Ignore page reports that already
    // contain the focused date and only follow real page navigation.
    final bool focusedOnPage = _calendarView == CalendarView.month
        ? focused.year == start.year && focused.month == start.month
        : !focused.isBefore(start) &&
              focused.isBefore(
                DateTime(start.year, start.month, start.day + 7),
              );

    if (focusedOnPage) {
      return;
    }

    setState(() {
      _focusedDay = start;
    });
  }

  void _onDateSelected(DateTime selectedDay, List<MedEvent> events) {
    final DateTime? previous = _selectedDay;
    if (previous == null || !isSameDay(previous, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = selectedDay;
      });

      _refreshSelectedEvents();
    }
  }

  /// Publishes the events of [_selectedDay] to the list below. The calendar
  /// and the header only rebuild through [setState]; this notifier keeps the
  /// event rows independent from them. Order is handled by [DayEventsList].
  void _refreshSelectedEvents() {
    if (_selectedDay == null) return;

    _selectedEvents.value = [..._getEventsForDay(_selectedDay!)];
  }

  Future<MedEvent?> showEvent(MedEvent value) async {
    MedEvent? result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SummaryPresentationPage(event: value)),
    );

    if (result != null && mounted) {
      final MedEvent updated = result;
      // Replacing old value with new event
      final int index = medEvents.indexOf(value);
      if (index != -1) {
        setState(() {
          medEvents[index] = updated;
          _rebuildEventsByDay();
        });
      }

      // Keeping the per-day index and the list below in sync
      _refreshSelectedEvents();

      // Saving new list
      widget.removeEvent(updated, value);
    }

    return result;
  }

  Future<bool?> removeEvent(MedEvent event) async {
    AlertDialog dialog = AlertDialog(
      title: const Text("del_event_title").tr(),
      content: const Text("del_event").tr(
        args: [
          event.quantity.toString(),
          event.medication.formattedDose,
          event.medication.name,
          // App locale, not the device's (see reminder_list.dart).
          DateFormat.yMMMEd(
            context.locale.toString(),
          ).add_Hm().format(event.datetime),
        ],
      ),
      actions: [const CancelButton(), const DeleteButton()],
    );

    // Show confirmation dialog
    bool? doRemove = await showDialog<bool>(
      context: context,
      builder: (_) => dialog,
    );

    if (doRemove == true && mounted) {
      // Removing event from list and rebuilding the calendar so its event
      // markers disappear immediately.
      setState(() {
        medEvents.remove(event);
        _rebuildEventsByDay();
      });

      // Keeping the per-day index and the list below in sync
      _refreshSelectedEvents();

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
    _rebuildEventsByDay();
    _selectedDay = _focusedDay;
    _selectedEvents = ValueNotifier(_getEventsForDay(_selectedDay!));
  }

  @override
  void didUpdateWidget(covariant SummaryCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!identical(oldWidget.medEvents, widget.medEvents)) {
      medEvents = widget.medEvents;
      _rebuildEventsByDay();
      _refreshSelectedEvents();
    }
  }

  @override
  void dispose() {
    _selectedEvents.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // The whole page scrolls as one: calendar, expand button and the events
    // of the selected day. Nothing is expanded to fill leftover space, so a
    // tall calendar simply pushes the rest down instead of overflowing.
    return SingleChildScrollView(
      child: Column(
        children: [
          ColoredBox(
            color: colors.surface,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // The grid spans the full width; day cells are square unless
                // height is capped (then they adapt to fit, see CalendarCarousel).
                final cellSize = constraints.maxWidth / DateTime.daysPerWeek;
                final rowCount = _calendarView == CalendarView.month
                    ? _weeksInMonth(_focusedDay)
                    : 1;
                const double chromeHeight = 96;
                final naturalHeight = chromeHeight + rowCount * cellSize;

                // Cap the calendar so something below it stays visible even on
                // large screens instead of eating the whole viewport.
                final double maxHeight =
                    MediaQuery.sizeOf(context).height * 0.6;

                return Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<CalendarView>(
                        showSelectedIcon: false,
                        segments: <ButtonSegment<CalendarView>>[
                          ButtonSegment<CalendarView>(
                            value: CalendarView.month,
                            label: Text("month".tr()),
                          ),
                          ButtonSegment<CalendarView>(
                            value: CalendarView.week,
                            label: Text("week".tr()),
                          ),
                        ],
                        selected: <CalendarView>{_calendarView},
                        onSelectionChanged: (Set<CalendarView> selection) {
                          setState(() {
                            _calendarView = selection.first;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      height: math.min(naturalHeight, maxHeight),
                      child: CalendarCarousel<MedEvent>(
                        view: _calendarView,
                        selectedDate: _selectedDay,
                        focusedDate: _focusedDay,
                        onDateSelected: _onDateSelected,
                        onPageChanged: _onPageChanged,
                        eventsForDate: (day) => _getEventsForDay(day),
                        theme: CalendarCarouselThemeData(
                          day: CalendarDayStyle(
                            textStyle: textTheme.bodyMedium?.copyWith(
                              color: colors.onSurface,
                            ),
                          ),
                          outsideMonth: CalendarDayStyle(
                            textStyle: textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          weekend: CalendarDayStyle(
                            textStyle: textTheme.bodyMedium?.copyWith(
                              color: colors.tertiary,
                            ),
                          ),
                          today: CalendarDayStyle(
                            backgroundColor: colors.primaryContainer,
                            textStyle: textTheme.bodyMedium?.copyWith(
                              color: colors.onPrimaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          selected: CalendarDayStyle(
                            backgroundColor: colors.primary,
                            textStyle: textTheme.bodyMedium?.copyWith(
                              color: colors.onPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          disabled: CalendarDayStyle(
                            textStyle: textTheme.bodyMedium?.copyWith(
                              color: colors.onSurface.withValues(alpha: 0.38),
                            ),
                          ),
                          header: CalendarHeaderStyle(
                            textStyle: textTheme.titleMedium?.copyWith(
                              color: colors.onSurface,
                            ),
                            iconColor: colors.onSurfaceVariant,
                          ),
                          weekday: CalendarWeekdayStyle(
                            textStyle: textTheme.labelMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          marker: CalendarMarkerStyle(
                            color: colors.primary,
                            selectedColor: colors.onPrimary,
                            maxVisible: 5,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.tonalIcon(
              onPressed: showSummaryForDay,
              icon: const Icon(Icons.open_in_full),
              label: Text("expand_summary".tr()),
            ),
          ),
          ValueListenableBuilder<List<MedEvent>>(
            valueListenable: _selectedEvents,
            builder: (context, events, _) => DayEventsList(
              events: events,
              onShowEvent: showEvent,
              onRemoveEvent: removeEvent,
            ),
          ),
        ],
      ),
    );
  }
}

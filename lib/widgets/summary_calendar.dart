import 'dart:math' as math;

import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/utils.dart';
import 'package:take_your_meds/data/providers.dart';
import 'package:take_your_meds/widgets/cancel_button.dart';
import 'package:take_your_meds/widgets/day_events_list.dart';
import 'package:take_your_meds/widgets/delete_button.dart';
import 'package:take_your_meds/pages/summary_presentation.dart';

class SummaryCalendar extends ConsumerStatefulWidget {
  const SummaryCalendar({super.key, required this.removeEvent});

  /// Called after a successful edit (`previousEvent != null`) or delete
  /// (`previousEvent == null`). Persisting the change is up to the page; the
  /// event stream then re-emits the updated list.
  final void Function(MedEvent event, MedEvent? previousEvent) removeEvent;

  @override
  ConsumerState<SummaryCalendar> createState() => SummaryCalendarState();
}

class SummaryCalendarState extends ConsumerState<SummaryCalendar> {
  DateTime? _selectedDay;
  DateTime _focusedDay = DateTime.now();
  CalendarView _calendarView = CalendarView.month;

  /// Events grouped by day, rebuilt only when the provider emits a new list.
  /// Every day lookup (calendar cells, list refreshes) is then a constant-time
  /// map hit instead of scanning the whole event list again and again.
  List<MedEvent>? _groupedSource;
  Map<DateTime, List<MedEvent>> _eventsByDay = <DateTime, List<MedEvent>>{};

  DateTime _dayKey(DateTime date) => DateTime(date.year, date.month, date.day);

  Map<DateTime, List<MedEvent>> _groupByDay(List<MedEvent> events) {
    if (!identical(_groupedSource, events)) {
      _groupedSource = events;
      final Map<DateTime, List<MedEvent>> byDay = <DateTime, List<MedEvent>>{};
      for (final event in events) {
        (byDay[_dayKey(event.datetime)] ??= <MedEvent>[]).add(event);
      }
      _eventsByDay = byDay;
    }
    return _eventsByDay;
  }

  /// Number of week rows [month] occupies in the calendar grid, including
  /// the days of neighboring months shown around it. The grid is Sunday-first,
  /// matching CalendarCarousel for the app's locales (verified: January 2027
  /// renders Dec 27..Feb 6 — 6 rows; February 2027 renders Jan 31..Mar 6 —
  /// 5 rows).
  int _weeksInMonth(DateTime month) {
    final first = DateTime(month.year, month.month);
    // Leading cells before the first Sunday column (Dart weekday: Sun = 7,
    // so `weekday % 7` is the offset back to that Sunday).
    final offset = first.weekday % DateTime.daysPerWeek;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    return ((offset + daysInMonth) / DateTime.daysPerWeek).ceil();
  }

  /// The inclusive date window covering exactly the days the calendar
  /// renders: the Sunday-first week around the focused day (week view), or
  /// the Sunday-first grid around the focused month (month view). The end
  /// bound is midnight after the last rendered day; an event stored at that
  /// exact instant never lands in a rendered cell (cells look days up by
  /// their midnight key), so the SQL bounds stay inclusive and simple.
  ///
  /// The window is the family key of `eventsWindowProvider`: changing month
  /// or view swaps the key, the previous window is disposed and the new one
  /// queried — the cost follows the visible grid, not the event history.
  (DateTime, DateTime) _visibleWindow() {
    final DateTime anchor = DateTime(
      _focusedDay.year,
      _focusedDay.month,
      _focusedDay.day,
    );

    if (_calendarView == CalendarView.week) {
      final DateTime start = anchor.subtract(
        Duration(days: anchor.weekday % DateTime.daysPerWeek),
      );
      return (start, start.add(Duration(days: DateTime.daysPerWeek)));
    }

    final DateTime first = DateTime(anchor.year, anchor.month);
    final DateTime start = first.subtract(
      Duration(days: first.weekday % DateTime.daysPerWeek),
    );
    return (
      start,
      start.add(Duration(days: _weeksInMonth(anchor) * DateTime.daysPerWeek)),
    );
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
    }
  }

  Future<MedEvent?> showEvent(MedEvent value) async {
    MedEvent? result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SummaryPresentationPage(event: value)),
    );

    if (result != null && mounted) {
      // Persist through the page: the events stream re-emits the updated list
      // and the calendar rebuilds itself from the provider.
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
      // Persist through the page: the events stream re-emits the updated list
      // and the calendar markers/list rebuild from the provider.
      widget.removeEvent(event, null);
    }

    return doRemove;
  }

  void showSummaryForDay() {
    // The expanded page reads the shared providers itself: only the day to
    // display has to travel through the route.
    Navigator.pushNamed(
      context,
      "/expanded_summary",
      arguments: {"day": _focusedDay},
    );
  }

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<MedEvent>> asyncEvents = ref.watch(
      eventsWindowProvider(_visibleWindow()),
    );
    if (asyncEvents.isLoading && !asyncEvents.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    if (asyncEvents.hasError && !asyncEvents.hasValue) {
      return Center(child: Text('${asyncEvents.error}'));
    }

    final Map<DateTime, List<MedEvent>> eventsByDay = _groupByDay(
      asyncEvents.value ?? const <MedEvent>[],
    );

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
                        eventsForDate: (day) =>
                            eventsByDay[_dayKey(day)] ?? const <MedEvent>[],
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
          DayEventsList(
            events: eventsByDay[_dayKey(_selectedDay!)] ?? const <MedEvent>[],
            onShowEvent: showEvent,
            onRemoveEvent: removeEvent,
          ),
        ],
      ),
    );
  }
}

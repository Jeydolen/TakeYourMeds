import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:take_your_meds/common/enums/mood.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/mood_event.dart';
import 'package:take_your_meds/common/theme/mood_theme.dart';
import 'package:take_your_meds/data/providers.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/pages/summary_presentation.dart';
import 'package:take_your_meds/widgets/cancel_button.dart';
import 'package:take_your_meds/widgets/delete_button.dart';
import 'package:take_your_meds/widgets/event_list.dart';

class ExpandedSummaryPage extends ConsumerStatefulWidget {
  const ExpandedSummaryPage({super.key});

  @override
  ConsumerState<ExpandedSummaryPage> createState() =>
      ExpandedSummaryPageState();
}

class ExpandedSummaryPageState extends ConsumerState<ExpandedSummaryPage> {
  late DateTime day;

  DateTime dateAtMidnight(DateTime time) {
    return DateTime(time.year, time.month, time.day);
  }

  void gotoDate(DateTime date) {
    // Recreate page with other day
    Navigator.pushReplacementNamed(
      context,
      "/expanded_summary",
      arguments: {"day": date},
    );
  }

  Future<void> showEvent(MedEvent event) async {
    final MedEvent? result = await Navigator.push<MedEvent>(
      context,
      MaterialPageRoute(builder: (_) => SummaryPresentationPage(event: event)),
    );

    if (result != null) {
      await EventRepository.update(result);
    }
  }

  Future<void> removeEvent(MedEvent event) async {
    final AlertDialog dialog = AlertDialog(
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
      actions: const [CancelButton(), DeleteButton()],
    );

    // Show confirmation dialog
    final bool? doRemove = await showDialog<bool>(
      context: context,
      builder: (_) => dialog,
    );

    if (doRemove == true) {
      await EventRepository.delete(event);
    }
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Text(title.tr(), style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }

  Widget _buildSummary(
    BuildContext context,
    List<MedEvent> dayEvents,
    List<MoodEvent> moods,
  ) {
    // The provider already scopes the stream to this day (one-day window);
    // the year/month/day check only guards the window's inclusive upper
    // bound — an event stored at exactly midnight of the next day.
    final List<MedEvent> medEvents = dayEvents
        .where(
          (MedEvent event) =>
              event.datetime.year == day.year &&
              event.datetime.month == day.month &&
              event.datetime.day == day.day,
        )
        .toList();

    final ThemeData theme = Theme.of(context);
    final MoodPalette moodPalette = MoodPalette.of(context);

    List<Map<String, dynamic>> total = [];
    for (MedEvent event in medEvents) {
      int index = total.indexWhere((element) => element["uid"] == event.uid);
      if (index == -1) {
        Medication eventMed = event.medication;
        Map<String, dynamic> el = {
          "uid": event.uid,
          "name":
              "${eventMed.name} ${eventMed.formattedDose} ${eventMed.unit.string}",
          "unit": eventMed.unit.string,
          "dose": eventMed.dose,
          "quantity": event.quantity,
        };

        total.add(el);
      } else {
        Map<String, dynamic> el = total[index];
        el["quantity"] = el["quantity"] + event.quantity;

        total[index] = el;
      }
    }

    List<Widget> totalWidgets = [];
    for (Map<String, dynamic> el in total) {
      totalWidgets.add(
        Card(
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
          child: ListTile(
            leading: CircleAvatar(child: Text("${el["quantity"]}x")),
            title: Text(el["name"].toString()),
            trailing: Text(
              "${formatDose(el["quantity"] * el["dose"])} ${el["unit"]}",
            ),
          ),
        ),
      );
    }

    List<Widget> moodWidgets = [];
    for (MoodEvent el in moods) {
      DateTime moodDate = el.datetime;
      Duration timeDiff = moodDate.difference(day);
      // Getting only moods for current day
      if (timeDiff.isNegative || timeDiff > const Duration(days: 1)) {
        continue;
      }
      Mood mood = el.mood;
      final Color background = moodPalette.backgroundFor(mood);
      final Color foreground = moodPalette.foregroundFor(mood);
      moodWidgets.add(
        Card(
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
          color: background,
          child: ListTile(
            leading: Icon(mood.icon, color: foreground),
            title: Text(
              tr(mood.string),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing: Text(
              DateFormat.Hm().format(moodDate),
              style: theme.textTheme.bodyMedium?.copyWith(color: foreground),
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const SizedBox(height: 12),
        _sectionTitle(context, "total"),
        ...totalWidgets,
        if (moodWidgets.isNotEmpty) ...[
          const SizedBox(height: 8),
          _sectionTitle(context, "mood"),
          ...moodWidgets,
        ],
        const SizedBox(height: 8),
        _sectionTitle(context, "summary"),
        EventList(medEvents, showEvent, removeEvent, key: UniqueKey()),
      ],
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dynamic arguments = ModalRoute.of(context)!.settings.arguments;

    if (arguments is Map && arguments["day"] is DateTime) {
      day = dateAtMidnight(arguments["day"] as DateTime);
    }
  }

  @override
  void initState() {
    super.initState();
    day = dateAtMidnight(DateTime.now());
  }

  String dateToString(DateTime date) {
    return DateFormat.yMd().format(date);
  }

  @override
  Widget build(BuildContext context) {
    String dayOfEvents = dateToString(day);
    DateTime dayBefore = day.subtract(const Duration(days: 1));
    DateTime dayAfter = day.add(const Duration(days: 1));

    // One-day window around [day] (inclusive upper bound is midnight of the
    // next day; the day filter in _buildSummary guards that edge). The window
    // is the family key of eventsWindowProvider: swiping to another day
    // re-creates the page with a new key and disposes the previous window.
    final AsyncValue<List<MedEvent>> asyncEvents = ref.watch(
      eventsWindowProvider((day, day.add(const Duration(days: 1)))),
    );
    final AsyncValue<List<MoodEvent>> asyncMoods = ref.watch(moodsProvider);

    Widget body;
    if ((asyncEvents.isLoading && !asyncEvents.hasValue) ||
        (asyncMoods.isLoading && !asyncMoods.hasValue)) {
      body = const Center(child: CircularProgressIndicator());
    } else if ((asyncEvents.hasError && !asyncEvents.hasValue) ||
        (asyncMoods.hasError && !asyncMoods.hasValue)) {
      final Object? error = asyncEvents.hasError && !asyncEvents.hasValue
          ? asyncEvents.error
          : asyncMoods.error;
      body = Center(child: Text('$error'));
    } else {
      body = _buildSummary(
        context,
        asyncEvents.value ?? const <MedEvent>[],
        asyncMoods.value ?? const <MoodEvent>[],
      );
    }

    // https://stackoverflow.com/questions/55050463/how-to-detect-swipe-in-flutter
    return SizedBox.expand(
      child: GestureDetector(
        onPanUpdate: (details) {
          // Swiping in right direction.
          if (details.delta.dx > 0) {
            gotoDate(dayBefore);
          }

          // Swiping in left direction.
          if (details.delta.dx < 0) {
            gotoDate(dayAfter);
          }
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text("expanded_summary".tr(args: [dayOfEvents])),
          ),
          bottomNavigationBar: BottomAppBar(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Tooltip(
                  message: "previous_day".tr(),
                  child: TextButton(
                    onPressed: () {
                      gotoDate(dayBefore);
                    },
                    child: Row(
                      children: [
                        const Icon(Icons.arrow_back),
                        const SizedBox(width: 8),
                        Text(dateToString(dayBefore)),
                      ],
                    ),
                  ),
                ),
                Tooltip(
                  message: "next_day".tr(),
                  child: TextButton(
                    onPressed: () {
                      gotoDate(dayAfter);
                    },
                    child: Row(
                      children: [
                        Text(dateToString(dayAfter)),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          body: body,
        ),
      ),
    );
  }
}

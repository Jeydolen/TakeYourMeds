import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/enums/mood.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/mood_event.dart';
import 'package:take_your_meds/common/theme/mood_theme.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/event_list.dart';

class ExpandedSummaryPage extends StatefulWidget {
  const ExpandedSummaryPage({super.key});

  @override
  State<StatefulWidget> createState() => ExpandedSummaryPageState();
}

class ExpandedSummaryPageState extends State<ExpandedSummaryPage> {
  Widget view = const Center(child: CircularProgressIndicator());
  List<dynamic> events = [];
  List<MedEvent> medEvents = [];
  Function? showEvt;
  Function? removeEvt;
  Function? getEvtForDay;
  late DateTime day;
  List<MoodEvent>? moods;

  void gotoDate(DateTime date) {
    // Recreate page with other day
    Navigator.pushReplacementNamed(
      context,
      "/expanded_summary",
      arguments: {
        "day": date,
        "show_event": showEvt,
        "remove_event": removeEvt,
        "get_events_for_day": getEvtForDay,
        "med_events": medEvents,
      },
    );
  }

  void showEvent(MedEvent event) async {
    if (showEvt != null) {
      dynamic result = await showEvt!(event);

      if (result != null) {
        medEvents[medEvents.indexOf(event)] = result;
        populateSummary();
      }
    }
  }

  void removeEvent(MedEvent event) async {
    if (removeEvt != null) {
      dynamic result = await removeEvt!(event);

      if (result is bool && result == true) {
        medEvents.remove(event);
        populateSummary();
      }
    }
  }

  Future<void> getMoods() async {
    var res = await MoodRepository.getAll();

    if (!mounted) {
      return;
    }

    setState(() {
      moods = res;
    });
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Text(title.tr(), style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }

  void populateSummary() async {
    if (moods == null) {
      await getMoods();
    }

    Widget body = Center(child: Text("nothing_show".tr()));

    if (mounted) {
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
      for (MoodEvent el in moods!) {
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

      body = ListView(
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

      setState(() {
        view = body;
      });
    }
  }

  DateTime dateAtMidnight(DateTime time) {
    return DateTime(time.year, time.month, time.day);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    dynamic events = ModalRoute.of(context)!.settings.arguments;

    if (events["get_events_for_day"] is Function) {
      getEvtForDay = events["get_events_for_day"];
    }

    if (events["day"] is DateTime) {
      day = dateAtMidnight(events["day"]);
      getMoods();
    }

    medEvents = getEvtForDay!(day);

    if (events["show_event"] is Function) {
      showEvt = events["show_event"];
    }

    if (events["remove_event"] is Function) {
      removeEvt = events["remove_event"];
    }

    // Do not forget to update view
    populateSummary();
  }

  @override
  void initState() {
    super.initState();

    setState(() {
      day = dateAtMidnight(DateTime.now());
    });
  }

  String dateToString(DateTime date) {
    return DateFormat.yMd().format(date);
  }

  @override
  Widget build(BuildContext context) {
    String dayOfEvents = dateToString(day);
    DateTime dayBefore = day.subtract(const Duration(days: 1));
    DateTime dayAfter = day.add(const Duration(days: 1));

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
          body: view,
        ),
      ),
    );
  }
}

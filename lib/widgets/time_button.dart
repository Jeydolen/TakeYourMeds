import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

class TimeButton extends StatefulWidget {
  const TimeButton({super.key, required this.onPressed, this.initialTime});

  final Function onPressed;
  final DateTime? initialTime;

  @override
  State<StatefulWidget> createState() => TimeButtonState();
}

class TimeButtonState extends State<TimeButton> {
  DateTime now = DateTime.now();

  @override
  void initState() {
    super.initState();

    if (widget.initialTime != null) {
      now = widget.initialTime!;
    }
  }

  @override
  void didUpdateWidget(covariant TimeButton oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Re-sync when the parent updates the time (e.g. after a "change day"
    // pick): without this the widget keeps its own stale date and a later
    // time pick rebuilds the DateTime from it, silently resetting the day
    // the user selected back to the one held here.
    if (widget.initialTime != oldWidget.initialTime &&
        widget.initialTime != null) {
      setState(() {
        now = widget.initialTime!;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: "select_time".tr(),
      child: OutlinedButton(
        onPressed: () async {
          TimeOfDay? tod = await showTimePicker(
            context: context,
            initialTime: TimeOfDay.fromDateTime(now),
          );

          if (tod != null) {
            DateTime newTime = DateTime(
              now.year,
              now.month,
              now.day,
              tod.hour,
              tod.minute,
            );

            widget.onPressed(newTime);
            setState(() {
              now = newTime;
            });
          }
        },
        child: Text(DateFormat.Hm().format(now)),
      ),
    );
  }
}

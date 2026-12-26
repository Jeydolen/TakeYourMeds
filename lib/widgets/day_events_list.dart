import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/widgets/medication_color_drop.dart';

/// The events registered for the day selected in [SummaryCalendar], as
/// tappable rows. Only that day's events are handed to this widget: no other
/// day's data is ever loaded into it (see [SummaryCalendarState] which keeps
/// events grouped per day once, then filters by selection).
class DayEventsList extends StatelessWidget {
  const DayEventsList({
    super.key,
    required this.events,
    required this.onShowEvent,
    required this.onRemoveEvent,
  });

  /// Events of the currently selected day (any order; sorted here).
  final List<MedEvent> events;

  /// Opens the presentation page for [event].
  final ValueChanged<MedEvent> onShowEvent;

  /// Prompts deletion of [event] (long press).
  final ValueChanged<MedEvent> onRemoveEvent;

  @override
  Widget build(BuildContext context) {
    // Newest first, consistently whatever the caller passes in.
    final sorted = [...events]
      ..sort((a, b) => b.datetime.compareTo(a.datetime));

    return Column(
      children: [
        for (final event in sorted)
          Card(
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
            child: ListTile(
              onTap: () => onShowEvent(event),
              onLongPress: () => onRemoveEvent(event),
              leading: MedicationColorDrop(color: event.medication.color),
              title: Text(event.medication.name),
              subtitle: Text(
                '${event.quantity}x ${event.medication.formattedDose} '
                '${event.medication.unit.string}',
              ),
              trailing: Text(event.time),
            ),
          ),
      ],
    );
  }
}

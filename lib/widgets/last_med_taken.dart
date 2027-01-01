import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/data/providers.dart';
import 'package:take_your_meds/data/repositories.dart';

class LastMedTaken extends ConsumerWidget {
  const LastMedTaken({super.key});

  Widget _eventText(BuildContext context, MedEvent? event, String type) {
    if (event == null) {
      return const SizedBox();
    }

    return SizedBox(
      width: MediaQuery.sizeOf(context).width * .8,
      child:
          Text(
            type,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontSize: 18),
          ).tr(
            args: [
              "${event.quantity} x ${tr(event.medication.unit.string)} ${event.medication.name}",
              // App locale, not the device's (see reminder_list.dart).
              DateFormat.Hm(
                context.locale.toString(),
              ).add_EEEE().format(event.datetime),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The provider streams are only opened when the database is usable so
    // the home page still renders in the degraded startup state. Each is a
    // single-row query (`ORDER BY date DESC LIMIT 1`): recording a dose
    // re-emits just the new top event, never the whole history.
    final AsyncValue<MedEvent?> asyncLast = isDatabaseAvailable
        ? ref.watch(lastEventProvider)
        : const AsyncData<MedEvent?>(null);
    final AsyncValue<MedEvent?> asyncLastFavorite = isDatabaseAvailable
        ? ref.watch(lastFavoriteEventProvider)
        : const AsyncData<MedEvent?>(null);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: _eventText(context, asyncLast.value, "last_taken"),
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _eventText(context, asyncLastFavorite.value, "last_favorite_taken"),
        ),
      ],
    );
  }
}

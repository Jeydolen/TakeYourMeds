import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:take_your_meds/data/repositories.dart';

class LastMedTaken extends StatefulWidget {
  const LastMedTaken({super.key});

  @override
  State<StatefulWidget> createState() => LastMedTakenState();
}

class LastMedTakenState extends State<LastMedTaken> {
  Widget lastTaken = const SizedBox();
  Widget lastFavoriteTaken = const SizedBox();

  @override
  void initState() {
    super.initState();
    initValues();
  }

  Future<void> initValues() async {
    final Widget? lastTakenWidget = await getLastTaken();
    final Widget? lastFavoriteWidget = await getLastTaken(isFavorite: true);

    if (!mounted) {
      return;
    }

    setState(() {
      lastTaken = lastTakenWidget ?? const SizedBox();
      lastFavoriteTaken = lastFavoriteWidget ?? const SizedBox();
    });
  }

  Future<Widget?> getLastTaken({bool isFavorite = false}) async {
    if (!isDatabaseAvailable) {
      return null;
    }

    final event = await EventRepository.latest(isFavorite: isFavorite);
    if (event == null || !mounted) {
      return null;
    }

    String type = isFavorite ? "last_favorite_taken" : "last_taken";

    return SizedBox(
      width: MediaQuery.of(context).size.width * .8,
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
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: lastTaken,
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: lastFavoriteTaken,
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/enums/mood.dart';
import 'package:take_your_meds/common/mood_event.dart';
import 'package:take_your_meds/common/theme/mood_theme.dart';
import 'package:take_your_meds/data/repositories.dart';

class MoodsWidget extends StatefulWidget {
  const MoodsWidget({super.key});

  @override
  State<MoodsWidget> createState() => MoodsWidgetState();
}

class MoodsWidgetState extends State<MoodsWidget> {
  Future<void> saveMood(Mood mood) async {
    await MoodRepository.insert(MoodEvent(mood, DateTime.now()));
  }

  Widget moodButton(Mood mood, MoodPalette palette) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: FilledButton.icon(
        onPressed: () => saveMood(mood),
        style: FilledButton.styleFrom(
          backgroundColor: palette.backgroundFor(mood),
          foregroundColor: palette.foregroundFor(mood),
          minimumSize: const Size.fromHeight(48),
        ),
        icon: Icon(mood.icon),
        label: Text(mood.string.tr()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final MoodPalette palette = MoodPalette.of(context);
    final List<Mood> moodValues = Mood.values
        .where((mood) => mood != Mood.none)
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          Center(child: Text("mood".tr(), style: theme.textTheme.titleLarge)),
          const SizedBox(height: 8),
          ...moodValues.map((mood) => moodButton(mood, palette)),
        ],
      ),
    );
  }
}

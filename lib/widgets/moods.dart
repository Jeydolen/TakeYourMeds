import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/enums/mood.dart';
import 'package:take_your_meds/common/mood_event.dart';
import 'package:take_your_meds/data/repositories.dart';

class MoodsWidget extends StatefulWidget {
  const MoodsWidget({super.key});

  @override
  State<StatefulWidget> createState() => MoodsWidgetState();
}

class MoodsWidgetState extends State<MoodsWidget> {
  Future<void> saveMood(Mood mood) async {
    await MoodRepository.insert(MoodEvent(mood, DateTime.now()));
  }

  Widget moodButton(Mood mood, Color foregroundColor) {
    return ElevatedButton(
      onPressed: () => saveMood(mood),
      style: ElevatedButton.styleFrom(
        backgroundColor: mood.moodColor,
        foregroundColor: foregroundColor,
      ),
      child: Text(mood.string).tr(),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<Mood> moodValues = List.from(Mood.values);
    moodValues.remove(Mood.none);

    // var brightness = MediaQuery.of(context).platformBrightness;
    // Color foregroundColor =
    //     brightness == Brightness.dark ? Colors.white : Colors.black;

    // Black color pass contrast test for all colors while white does not
    Color foregroundColor = Colors.black;

    List<Widget> moods =
        moodValues.map((e) => moodButton(e, foregroundColor)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Center(
          child: const Text("mood", style: TextStyle(fontSize: 25.0)).tr(),
        ),
        ...moods,
      ],
    );
  }
}

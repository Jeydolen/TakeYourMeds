enum Mood {
  none(string: "none", value: 999),
  good(string: "good", value: 1),
  meh(string: "meh", value: 0),
  bad(string: "bad", value: -1);

  const Mood({required this.string, required this.value});

  static String? getStringFromValue(int value) {
    Mood mood = Mood.fromValue(value);

    if (mood == Mood.none) {
      return null;
    }

    return mood.string;
  }

  static Mood fromValue(int value) {
    Mood mood = Mood.values.firstWhere(
      (element) => element.value == value,
      orElse: () => Mood.none,
    );

    return mood;
  }

  final String string;
  final int value;
}

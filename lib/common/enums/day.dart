enum Day {
  monday("mon", 1),
  tuesday("tue", 2),
  wednesday("wed", 3),
  thursday("thu", 4),
  friday("fri", 5),
  saturday("sat", 6),
  sunday("sun", 7);

  const Day(this.string, this.weekDay);

  static Day? fromString(String s) {
    // firstWhere throws a StateError (an Error, not an Exception) when no
    // value matches, so the handler must be generic to actually catch it.
    try {
      return Day.values.firstWhere((day) => day.string == s);
    } catch (_) {
      return null;
    }
  }

  final int weekDay;
  final String string;
}

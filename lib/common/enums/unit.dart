enum Unit {
  occur(string: "occur."),
  drops(string: "drops"),
  mg(string: "mg"),
  ml(string: "ml"),
  cl(string: "cl"),
  g(string: "g"),
  l(string: "l");

  const Unit({required this.string});
  final String string;

  List<String> toList() => Unit.values.map((e) => e.string).toList();

  /// Parses a stored unit label, returning `null` for unknown values so that
  /// callers can decide on a fallback instead of throwing.
  static Unit? fromString(String value) {
    // firstWhere throws a StateError (an Error, not an Exception) when no
    // value matches, so the handler must be generic to actually catch it.
    try {
      return Unit.values.firstWhere((unit) => unit.string == value);
    } catch (_) {
      return null;
    }
  }
}

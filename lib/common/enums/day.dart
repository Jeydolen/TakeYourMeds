import 'dart:convert';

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

  /// Parses a `days` value into canonical day keys ("mon", "tue", ...).
  ///
  /// Accepts every shape the column has held over time: a JSON-encoded
  /// list (`'["mon","wed"]'`, the current format), an already-decoded
  /// list, and the JSON-encoded map of active days (`'{"mon":true,
  /// "tue":false}'`) that v2.1.0 exports carried. Unknown keys are
  /// filtered out, duplicates removed, and anything unparseable yields
  /// an empty list instead of throwing.
  static List<String> parseDays(Object? value) {
    final Object? decoded;
    if (value is String && value.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(value);
      } catch (_) {
        return const [];
      }
    } else {
      decoded = value;
    }

    final List<String> days = <String>[];
    if (decoded is Map) {
      for (final MapEntry<Object?, Object?> entry in decoded.entries) {
        final Object? active = entry.value;
        if (active == true || (active is num && active.toDouble() != 0)) {
          _addUniqueDay(days, entry.key);
        }
      }
    } else if (decoded is List) {
      for (final Object? entry in decoded) {
        _addUniqueDay(days, entry);
      }
    }
    return days;
  }

  static void _addUniqueDay(List<String> days, Object? key) {
    final String? canonical = fromString(
      (key ?? '').toString().trim().toLowerCase(),
    )?.string;
    if (canonical != null && !days.contains(canonical)) {
      days.add(canonical);
    }
  }

  final int weekDay;
  final String string;
}

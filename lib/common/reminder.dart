import 'dart:convert';

/// A scheduled alarm for a medication (or for "none", as before).
///
/// Replaces the raw `Map<String, dynamic>` rows that used to travel between
/// the reminder screens and the database. Fields mirror the `reminders`
/// table: [enabled] and [recurrent] are booleans mapped from INTEGER 0/1,
/// [time] is the full datetime (stored as an ISO-8601 string), [days] holds
/// the active day keys ("mon", "tue", ...) — stored as JSON and null when not
/// recurrent.
class Reminder {
  final int? id;
  final bool enabled;
  final bool recurrent;

  /// Date + hour of the alarm, exactly like previous releases (the column is
  /// named `time` but holds a full datetime).
  final DateTime time;

  /// Active day keys. Non-recurrent reminders always have an empty list here
  /// (and store `NULL` in the `days` column).
  final List<String> days;

  /// Medication being reminded of, `null` for medication-agnostic alarms.
  final String? medUid;

  const Reminder({
    this.id,
    required this.enabled,
    required this.recurrent,
    required this.time,
    this.days = const [],
    this.medUid,
  });

  /// Builds the reminder inserted by the "add reminder" form. Kept as a pure
  /// static mapping so it can be unit-tested: [days] is only meaningful for
  /// recurrent reminders, otherwise it stays empty (and is stored as NULL).
  static Reminder fromSelection({
    required bool enabled,
    required bool recurrent,
    required DateTime time,
    Map<String, bool>? selectedDays,
    String? medUid,
  }) {
    final List<String> activeDays =
        (selectedDays ?? const <String, bool>{})
            .entries
            .where((entry) => entry.value)
            .map((entry) => entry.key)
            .toList();

    return Reminder(
      enabled: enabled,
      recurrent: recurrent,
      time: time,
      days: recurrent && activeDays.isNotEmpty ? activeDays : const [],
      medUid: medUid,
    );
  }

  Reminder copyWith({
    int? id,
    bool? enabled,
    bool? recurrent,
    DateTime? time,
    List<String>? days,
    String? medUid,
  }) {
    return Reminder(
      id: id ?? this.id,
      enabled: enabled ?? this.enabled,
      recurrent: recurrent ?? this.recurrent,
      time: time ?? this.time,
      days: days ?? this.days,
      medUid: medUid ?? this.medUid,
    );
  }

  /// Serialization used by the full-data export (see import_export.dart).
  /// [days] mirrors the database column: an embedded JSON string, or NULL
  /// when it is not meaningful (non-recurrent alarm).
  Map<String, dynamic> toJson() {
    return {
      if (id != null) "id": id,
      "enabled": enabled ? 1 : 0,
      "recurrent": recurrent ? 1 : 0,
      "time": time.toIso8601String(),
      "days": recurrent && days.isNotEmpty ? jsonEncode(days) : null,
      "med_uid": medUid,
    };
  }
}
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:take_your_meds/common/enums/day.dart';
import 'package:take_your_meds/common/enums/mood.dart';
import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/mood_event.dart';
import 'package:take_your_meds/common/reminder.dart';
import 'package:take_your_meds/data/app_database.dart';

/// Shape of a full-data JSON export understood by [DataImporter].
///
/// - [v3]: the current domain-object format written by the export option.
///   Events flatten their medication fields and carry an `iso8601_date`;
///   moods carry `mood` (int value) and `mood_string`.
/// - [v21]: the raw SQLite row dump of v2.1.0. Events reference the med with
///   `med_uid`, moods store `mood_int`, dates are ISO-8601 `date` strings.
enum ImportFileFormat { v3, v21 }

/// Thrown when a document cannot be understood as an export at all (not a
/// JSON object, or missing every known table key). Maps to the
/// `invalid_format` user-facing message.
class ImportFormatException implements Exception {
  const ImportFormatException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// An event parsed but not yet attached to a [Medication]: the merge
/// executor resolves [medUid] against the database and the medications
/// being imported, and drops the event when there is no match (the old
/// `INNER JOIN` semantics of the event lists).
class ParsedEvent {
  const ParsedEvent(this.medUid, this.quantity, this.time, this.reason);

  final String medUid;
  final int quantity;
  final DateTime time;
  final String? reason;
}

/// Every element of an export document, normalized to domain objects.
///
/// Rows that cannot be understood (missing name/dose/date, unknown mood,
/// bad quantity, ...) are dropped one by one and counted in [skipped]
/// instead of aborting the whole import.
class ParsedData {
  const ParsedData({
    required this.format,
    required this.meds,
    required this.events,
    required this.moods,
    required this.reminders,
    required this.skipped,
  });

  final ImportFileFormat format;
  final List<Medication> meds;
  final List<ParsedEvent> events;
  final List<MoodEvent> moods;
  final List<Reminder> reminders;

  /// Number of rows dropped during parsing (invalid values, orphan
  /// references handled later are counted by the merge executor).
  final int skipped;
}

/// What the user selected in the import dialog. [medUids] holds the uids of
/// the medications to merge (all selected by default); the other flags
/// toggle whole data categories (also all on by default).
class ImportSelection {
  const ImportSelection({
    required this.medUids,
    this.events = true,
    this.moods = true,
    this.reminders = true,
  });

  final Set<String> medUids;
  final bool events;
  final bool moods;
  final bool reminders;
}

/// Counters produced by a merge execution. [isEmpty] is true when nothing
/// was written (e.g. re-importing an already-imported file).
class ImportSummary {
  const ImportSummary({
    required this.meds,
    required this.events,
    required this.moods,
    required this.reminders,
    required this.skipped,
  });

  /// Medications actually written (inserted or changed). Existing rows
  /// that already carry the file's values are not counted, so re-importing
  /// an unchanged file reports no medication.
  final int meds;

  /// Events actually inserted (duplicates are not counted).
  final int events;

  /// Moods actually inserted (duplicates are not counted).
  final int moods;

  /// Reminders actually inserted (duplicates and orphaned meds are not
  /// counted; orphans add to [skipped] as well).
  final int reminders;

  /// Rows dropped: parse-time invalid entries plus reminders referencing a
  /// medication that neither exists in the database nor is being imported.
  final int skipped;

  bool get isEmpty => meds + events + moods + reminders == 0;
}

/// Parses and merges full-data JSON exports (v3.0.0 domain format and the
/// v2.1.0 raw-row dump), with automatic format detection.
///
/// The merge is an upsert: existing medications are matched on `uid` and
/// only their editable fields (name/dose/unit/notes/color) are rewritten —
/// `id`, `favorite`, `active` and `order_int` keep their current values.
/// Events are deduplicated on `(med_uid, date)`, moods on the exact ISO
/// datetime and reminders on `(time, med_uid, days)`, so re-importing the same
/// file is a no-op. Data the user did not select is left untouched.
abstract final class DataImporter {
  /// Parses [json] (the decoded document) into normalized domain objects.
  ///
  /// Throws an [ImportFormatException] when the document is not an object
  /// or contains none of the `meds`/`events`/`moods`/`reminders` keys.
  static ParsedData parse(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const ImportFormatException('Not a JSON object');
    }

    final List<dynamic>? medsRaw = _table(json, 'meds');
    final List<dynamic>? eventsRaw = _table(json, 'events');
    final List<dynamic>? moodsRaw = _table(json, 'moods');
    final List<dynamic>? remindersRaw = _table(json, 'reminders');

    if (medsRaw == null &&
        eventsRaw == null &&
        moodsRaw == null &&
        remindersRaw == null) {
      throw const ImportFormatException('No known table in the document');
    }

    final ImportFileFormat format = _detectFormat(
      medsRaw: medsRaw,
      eventsRaw: eventsRaw,
      moodsRaw: moodsRaw,
    );

    int skipped = 0;

    final List<Medication> meds = <Medication>[];
    for (final dynamic row in (medsRaw ?? const <dynamic>[])) {
      final Medication? med = row is Map<String, dynamic>
          ? _parseMed(row)
          : null;
      if (med == null) {
        skipped++;
        continue;
      }
      meds.add(med);
    }

    final List<ParsedEvent> events = <ParsedEvent>[];
    for (final dynamic row in (eventsRaw ?? const <dynamic>[])) {
      final ParsedEvent? event = row is Map<String, dynamic>
          ? _parseEvent(row, format)
          : null;
      if (event == null) {
        skipped++;
        continue;
      }
      events.add(event);
    }

    final List<MoodEvent> moods = <MoodEvent>[];
    for (final dynamic row in (moodsRaw ?? const <dynamic>[])) {
      final MoodEvent? mood = row is Map<String, dynamic>
          ? _parseMood(row, format)
          : null;
      if (mood == null) {
        skipped++;
        continue;
      }
      moods.add(mood);
    }

    final List<Reminder> reminders = <Reminder>[];
    for (final dynamic row in (remindersRaw ?? const <dynamic>[])) {
      final Reminder? reminder = row is Map<String, dynamic>
          ? _parseReminder(row)
          : null;
      if (reminder == null) {
        skipped++;
        continue;
      }
      reminders.add(reminder);
    }

    return ParsedData(
      format: format,
      meds: meds,
      events: events,
      moods: moods,
      reminders: reminders,
      skipped: skipped,
    );
  }

  /// Reads one of the four known tables. A missing table is `null` (the
  /// document may legitimately carry only some of them); a present-but-
  /// not-a-list value (`"oups"`, `{}`, ...) is a corrupted or truncated
  /// document: it aborts the parse with an [ImportFormatException] instead
  /// of an uncaught `TypeError`.
  static List<dynamic>? _table(Map<String, dynamic> json, String key) {
    final Object? value = json[key];
    if (value == null) {
      return null;
    }
    if (value is List) {
      return value;
    }
    throw ImportFormatException('The "$key" table is not a list');
  }

  /// Merges [data] into [database] following [selection], in a single
  /// transaction. Returns what was written; entries that were already in
  /// the database are silently skipped (idempotent re-import).
  static Future<ImportSummary> merge(
    ParsedData data,
    ImportSelection selection,
    AppDatabase database,
  ) async {
    int medsWritten = 0;
    int eventsWritten = 0;
    int moodsWritten = 0;
    int remindersWritten = 0;
    int skipped = data.skipped;

    await database.transaction(() async {
      // Existing medications, indexed by uid for the upsert.
      final List<MedRow> existingMeds = await database.select(database.meds).get();
      final Map<String, MedRow> medsByUid = Map.fromEntries(
        existingMeds.map((MedRow row) => MapEntry(row.uid, row)),
      );

      // Medications first: events and reminders reference them by uid.
      // Only the meds the user selected are written; the rest of the
      // database stays untouched.
      final Set<String> knownUids = Set<String>.of(medsByUid.keys);
      // Medications deselected in the dialog: all their data in the file
      // (events and reminders) is excluded too, even when the medication
      // already exists in the database.
      final Set<String> excludedUids = <String>{
        for (final Medication med in data.meds)
          if (!selection.medUids.contains(med.uid)) med.uid,
      };
      int nextOrderInt = _nextOrderInt(existingMeds);

      for (final Medication med in data.meds) {
        if (!selection.medUids.contains(med.uid)) {
          continue;
        }

        final MedRow? existing = medsByUid[med.uid];
        if (existing == null) {
          await database
              .into(database.meds)
              .insert(
                MedCompanion.insert(
                  uid: med.uid,
                  name: med.name,
                  dose: med.dose,
                  unit: med.unit.string,
                  notes: Value(med.notes),
                  color: Value(med.color),
                  favorite: Value(med.favorite ? 1 : 0),
                  active: Value(med.active ? 1 : 0),
                  orderInt: nextOrderInt,
                ),
              );
          nextOrderInt++;
          medsWritten++;
        } else if (!_sameMed(existing, med)) {
          // Upsert: editable fields only. id/favorite/active/order_int keep
          // their current values on purpose. A row that already carries
          // exactly these values is not rewritten, so re-importing an
          // unchanged file counts no medication.
          await (database.update(database.meds)
                ..where((t) => t.uid.equals(med.uid)))
              .write(
                MedCompanion(
                  name: Value(med.name),
                  dose: Value(med.dose),
                  unit: Value(med.unit.string),
                  notes: Value(med.notes),
                  color: Value(med.color),
                ),
              );
          medsWritten++;
        }
        // Either way the medication is now part of the import: events and
        // reminders referencing its uid must be able to resolve it.
        knownUids.add(med.uid);
      }

      // Events: deduplicated on (med_uid, date); rows whose medication is
      // neither imported nor already in the database are dropped, as are
      // the data of medications the user deselected.
      if (selection.events && data.events.isNotEmpty) {
        final Set<String> seen = await _eventKeys(database, knownUids);

        for (final ParsedEvent event in data.events) {
          if (excludedUids.contains(event.medUid) ||
              !knownUids.contains(event.medUid)) {
            skipped++;
            continue;
          }

          final String iso = event.time.toIso8601String();
          final String key = '${event.medUid}|$iso';
          if (seen.contains(key)) {
            continue; // already imported: no-op
          }
          seen.add(key);

          await database
              .into(database.events)
              .insert(
                EventCompanion.insert(
                  date: Value(iso),
                  quantity: Value(event.quantity),
                  reason: Value(event.reason),
                  medUid: Value(event.medUid),
                ),
              );
          eventsWritten++;
        }
      }

      // Moods: deduplicated on the exact ISO datetime.
      if (selection.moods && data.moods.isNotEmpty) {
        final Set<String> seenDates = <String>{
          for (final MoodRow row in await database.select(database.moods).get())
            if (row.date != null)
              // Normalize through parsing so equivalent spellings of the
              // same instant deduplicate (legacy rows may differ).
              DateTime.tryParse(row.date!)?.toIso8601String() ?? row.date!,
        };

        for (final MoodEvent mood in data.moods) {
          final String iso = mood.datetime.toIso8601String();
          if (seenDates.contains(iso)) {
            continue;
          }
          seenDates.add(iso);

          await database
              .into(database.moods)
              .insert(
                MoodCompanion.insert(
                  moodInt: Value(mood.mood.value),
                  mood: Value(mood.mood.string),
                  date: Value(iso),
                ),
              );
          moodsWritten++;
        }
      }

      // Reminders: deduplicated on (time, med_uid, days). A reminder is
      // skipped when it references a medication that neither exists in the
      // database nor is being imported (orphan).
      if (selection.reminders && data.reminders.isNotEmpty) {
        final Set<String> seen = await _reminderKeys(database);

        for (final Reminder reminder in data.reminders) {
          final String? medUid = reminder.medUid;
          if (medUid != null &&
              (excludedUids.contains(medUid) ||
                  !knownUids.contains(medUid))) {
            skipped++;
            continue;
          }

          final String key = _reminderKey(
            reminder.time.toIso8601String(),
            medUid,
            reminder.days,
          );
          if (seen.contains(key)) {
            continue;
          }
          seen.add(key);

          await database
              .into(database.reminders)
              .insert(
                ReminderCompanion.insert(
                  enabled: Value(reminder.enabled ? 1 : 0),
                  recurrent: Value(reminder.recurrent ? 1 : 0),
                  time: Value(reminder.time.toIso8601String()),
                  days: reminder.days.isEmpty
                      ? const Value.absent()
                      : Value(jsonEncode(reminder.days)),
                  medUid: Value(reminder.medUid),
                ),
              );
          remindersWritten++;
        }
      }
    });

    return ImportSummary(
      meds: medsWritten,
      events: eventsWritten,
      moods: moodsWritten,
      reminders: remindersWritten,
      skipped: skipped,
    );
  }

  // ---------------------------------------------------------------------
  // Format detection
  // ---------------------------------------------------------------------

  /// Distinguishes the two export shapes by the fields their rows carry.
  /// Events are the most reliable signal (`iso8601_date` + flattened med
  /// fields for v3 vs `med_uid` for v2.1.0), moods are the fallback. When
  /// every table is empty the default (v3) is returned — there is nothing
  /// to import either way.
  static ImportFileFormat _detectFormat({
    List<dynamic>? medsRaw,
    List<dynamic>? eventsRaw,
    List<dynamic>? moodsRaw,
  }) {
    for (final dynamic row in (eventsRaw ?? const <dynamic>[])) {
      if (row is! Map<String, dynamic>) {
        continue;
      }
      if (row.containsKey('iso8601_date')) {
        return ImportFileFormat.v3;
      }
      if (row.containsKey('med_uid')) {
        return ImportFileFormat.v21;
      }
    }

    for (final dynamic row in (moodsRaw ?? const <dynamic>[])) {
      if (row is! Map<String, dynamic>) {
        continue;
      }
      if (row.containsKey('mood_string') || row.containsKey('iso8601_date')) {
        return ImportFileFormat.v3;
      }
      if (row.containsKey('mood_int')) {
        return ImportFileFormat.v21;
      }
    }

    return ImportFileFormat.v3;
  }

  // ---------------------------------------------------------------------
  // Row parsing (tolerant: legacy shapes and type quirks are absorbed)
  // ---------------------------------------------------------------------

  /// Medications share the same row shape in both formats (`uid`, `name`,
  /// `dose`, `unit`, `notes`, `color`, `favorite`, `active`, `order_int`).
  static Medication? _parseMed(Map<String, dynamic> row) {
    final String name = (row['name'] ?? '').toString().trim();
    if (name.isEmpty) {
      return null;
    }

    final double? dose = _parseDose(row['dose']);
    if (dose == null) {
      return null;
    }

    final String uid = _textOrNull(row['uid']) ?? const Uuid().v4();

    return Medication(
      name,
      dose,
      Unit.fromString((row['unit'] ?? '').toString()) ?? Unit.occur,
      (row['notes'] ?? '').toString(),
      uid,
      color: _parseColor(row['color']),
      favorite: _parseBool(row['favorite']),
      active: _parseBool(row['active'], fallback: true),
      orderInt: _parseNonNegativeInt(row['order_int']) ?? 0,
    );
  }

  static ParsedEvent? _parseEvent(Map<String, dynamic> row, ImportFileFormat format) {
    // v3 events flatten their medication (uid at the top level); v2.1.0
    // events reference it through med_uid.
    final Object? rawUid = format == ImportFileFormat.v3
        ? row['uid']
        : row['med_uid'];
    final String? medUid = _textOrNull(rawUid);
    if (medUid == null) {
      return null;
    }

    // The localized `date`/`time` fields of v3 exports are ignored on
    // purpose: only the machine-readable iso8601_date is trusted.
    final Object? rawDate = format == ImportFileFormat.v3
        ? row['iso8601_date']
        : row['date'];
    final DateTime? time = _parseIso(rawDate);
    if (time == null) {
      return null;
    }

    final int? quantity = _parseQuantity(row['quantity']);
    if (quantity == null) {
      return null;
    }

    return ParsedEvent(
      medUid,
      quantity,
      time,
      _textOrNull(row['reason']),
    );
  }

  /// Mood rows differ between formats: v3 carries `mood` (int value) plus
  /// `mood_string` and `iso8601_date`; v2.1.0 carries `mood_int`, the
  /// localized label in `mood` and an ISO `date`. Values outside the real
  /// mood set (including the `none` placeholder) are rejected.
  static MoodEvent? _parseMood(Map<String, dynamic> row, ImportFileFormat format) {
    final bool isV3 = format == ImportFileFormat.v3;
    final DateTime? time = _parseIso(
      isV3 ? row['iso8601_date'] : row['date'],
    );
    if (time == null) {
      return null;
    }

    int? value = _parseMoodValue(isV3 ? row['mood'] : row['mood_int']);
    if (value == null) {
      // Fall back to the human-readable label.
      final String? label = _textOrNull(isV3 ? row['mood_string'] : row['mood']);
      if (label != null) {
        for (final Mood mood in Mood.values) {
          if (mood.string == label.trim().toLowerCase()) {
            value = mood.value;
            break;
          }
        }
      }
    }

    // Only real moods: the `none` placeholder (999) is never a log.
    if (value == null ||
        value == Mood.none.value ||
        Mood.fromValue(value) == Mood.none) {
      return null;
    }

    return MoodEvent(Mood.fromValue(value), time);
  }

  /// Reminder rows have the same shape in both formats.
  static Reminder? _parseReminder(Map<String, dynamic> row) {
    final DateTime? time = _parseIso(row['time']);
    if (time == null) {
      return null;
    }

    final bool recurrent = _parseBool(row['recurrent']);
    final List<String> days = recurrent ? _parseDays(row['days']) : const [];

    return Reminder(
      enabled: _parseBool(row['enabled']),
      recurrent: recurrent,
      time: time,
      days: days,
      medUid: _textOrNull(row['med_uid']),
    );
  }

  // ---------------------------------------------------------------------
  // Tolerant scalar parsers
  // ---------------------------------------------------------------------

  /// Dose accepts int, double and String (legacy releases sometimes stored
  /// the dose as TEXT). Negative and non-finite values are rejected; the
  /// Medication constructor also asserts `dose >= 0`.
  static double? _parseDose(Object? value) {
    if (value is num) {
      final double dose = value.toDouble();
      return (dose.isFinite && dose >= 0) ? dose : null;
    }
    if (value is String) {
      return Medication.parseDose(value);
    }
    return null;
  }

  /// INTEGER 0/1 columns, but also native booleans and their string form.
  static bool _parseBool(Object? value, {bool fallback = false}) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value.toInt() != 0;
    }
    if (value is String) {
      final String text = value.trim().toLowerCase();
      if (text == 'true' || text == '1') {
        return true;
      }
      if (text == 'false' || text == '0') {
        return false;
      }
    }
    return fallback;
  }

  /// `-1` was the legacy "no custom color" marker; `null` stays `null`.
  static int? _parseColor(Object? value) {
    final int? color = value is num
        ? value.toInt()
        : int.tryParse((value ?? '').toString());
    return (color == null || color == -1) ? null : color;
  }

  /// Quantity tolerates the TEXT values legacy rows carried, but negative
  /// counts are rejected: they make the event invalid and it is skipped
  /// (and counted) instead of corrupting the log.
  static int? _parseQuantity(Object? value) {
    if (value is num) {
      return value >= 0 ? value.toInt() : null;
    }
    if (value is String) {
      final int? quantity = int.tryParse(value.trim());
      if (quantity != null) {
        return quantity >= 0 ? quantity : null;
      }
      // "2.0" and friends: parse as double then truncate.
      final double? asDouble = double.tryParse(value.trim());
      return (asDouble != null && asDouble.isFinite && asDouble >= 0)
          ? asDouble.toInt()
          : null;
    }
    return null;
  }

  static int? _parseInt(Object? value) {
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value.trim());
    }
    return null;
  }

  /// Like [_parseInt] but also rejects negative values (mapping them to
  /// `null`): a negative list position is invalid, callers fall back to a
  /// sane default instead.
  static int? _parseNonNegativeInt(Object? value) {
    final int? parsed = _parseInt(value);
    return (parsed == null || parsed < 0) ? null : parsed;
  }

  /// Mood values are ints (v3 `mood`, v2.1.0 `mood_int`); a legacy TEXT
  /// value is parsed when it looks like one.
  static int? _parseMoodValue(Object? value) {
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value.trim());
    }
    return null;
  }

  /// `days` mirrors the database column and its legacy shapes: see
  /// [Day.parseDays] for the accepted formats (JSON list, decoded list or
  /// the v2.1.0 JSON object). Unknown day keys are filtered out instead of
  /// crashing the import.
  static List<String> _parseDays(Object? value) => Day.parseDays(value);

  static DateTime? _parseIso(Object? value) {
    final String? text = _textOrNull(value);
    if (text == null) {
      return null;
    }
    return DateTime.tryParse(text);
  }

  /// Non-blank strings only: empty strings are treated as missing values.
  static String? _textOrNull(Object? value) {
    if (value == null) {
      return null;
    }
    final String text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  // ---------------------------------------------------------------------
  // Merge helpers
  // ---------------------------------------------------------------------

  /// Smallest unused `order_int` among existing medications (same rule as
  /// [MedRepository.nextOrderInt], computed inside the import transaction).
  static int _nextOrderInt(List<MedRow> rows) {
    int maxOrderInt = -1;
    for (final MedRow row in rows) {
      if (row.orderInt > maxOrderInt) {
        maxOrderInt = row.orderInt;
      }
    }
    return maxOrderInt + 1;
  }

  /// True when an existing row already carries exactly the editable fields
  /// of [med] (name/dose/unit/notes/color): the upsert can then be skipped
  /// so re-importing an unchanged file counts nothing as written.
  static bool _sameMed(MedRow row, Medication med) {
    return row.name == med.name &&
        row.dose == med.dose &&
        row.unit == med.unit.string &&
        (row.notes ?? '') == med.notes &&
        _normalizedColor(row.color) == med.color;
  }

  /// Same normalization as the parser: `-1` and NULL both mean "no color"
  /// (legacy rows kept `-1` as the marker).
  static int? _normalizedColor(int? color) {
    return (color == null || color == -1) ? null : color;
  }

  /// Dedup keys of the events already stored for the medications involved
  /// in the import (`(med_uid, ISO date)` pairs).
  static Future<Set<String>> _eventKeys(AppDatabase database, Set<String> uids) async {
    final Set<String> keys = <String>{};
    final List<EventRow> rows = await (database.select(
      database.events,
    )..where((t) => t.medUid.isNotNull())).get();

    for (final EventRow row in rows) {
      if (row.medUid == null || row.date == null) {
        continue;
      }
      if (!uids.contains(row.medUid!)) {
        continue;
      }
      // Normalize through parsing so that equivalent spellings of the same
      // instant deduplicate (legacy rows may carry different formats).
      final DateTime? date = DateTime.tryParse(row.date!);
      final String iso = date?.toIso8601String() ?? row.date!;
      keys.add('${row.medUid!}|$iso');
    }
    return keys;
  }

  /// Dedup keys of every stored reminder: `(time, med_uid, days)`.
  static Future<Set<String>> _reminderKeys(AppDatabase database) async {
    final Set<String> keys = <String>{};
    final List<ReminderRow> rows = await database.select(database.reminders).get();

    for (final ReminderRow row in rows) {
      final DateTime? time = DateTime.tryParse(row.time ?? '');
      final String iso = time?.toIso8601String() ?? row.time ?? '';
      final List<String> days = _parseDays(row.days);
      keys.add(_reminderKey(iso, row.medUid, days));
    }
    return keys;
  }

  static String _reminderKey(String iso, String? medUid, List<String> days) {
    // Copy before sorting: callers may pass unmodifiable lists (const []).
    final List<String> sortedDays = List<String>.of(days)..sort();
    return '$iso|${medUid ?? ''}|${sortedDays.join(',')}';
  }
}

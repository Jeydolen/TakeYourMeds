import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:take_your_meds/common/enums/day.dart';
import 'package:take_your_meds/common/enums/mood.dart';
import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/event_date_range.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/mood_event.dart';
import 'package:take_your_meds/common/reminder.dart';

import 'app_database.dart';

export 'app_database.dart' show AppDatabase, isDatabaseAvailable;

/// Database-wide reset used by the "reset database" action in the misc page.
///
/// Deletes every row of every table in a single transaction, so the database
/// is never left half-empty: either everything is gone or nothing is. The
/// schema itself is untouched — the app can keep writing right away.
abstract final class DatabaseRepository {
  static Future<void> resetAll(AppDatabase database) async {
    await database.transaction(() async {
      await database.delete(database.meds).go();
      await database.delete(database.events).go();
      await database.delete(database.moods).go();
      await database.delete(database.reminders).go();
    });
  }
}

/// Medication persistence.
///
/// Replaces the hand-written `DatabaseHandler` maps: screens now receive and
/// return typed [Medication] objects instead of raw `Map<String, dynamic>`
/// rows. Legacy quirks of the previous sqflite schema are absorbed while
/// reading (`-1` colors become `null`, INTEGER booleans come back as `bool`).
abstract final class MedRepository {
  /// Maps a table row to a domain object. Values that legacy releases wrote
  /// outside of the current contract (unknown units) fall back to safe
  /// defaults instead of crashing whole lists.
  static Medication fromRow(MedRow data) {
    return Medication(
      data.name,
      data.dose,
      Unit.fromString(data.unit) ?? Unit.occur,
      data.notes ?? "",
      data.uid,
      id: data.id,
      color: (data.color == null || data.color == -1) ? null : data.color,
      favorite: data.favorite != 0,
      active: data.active != 0,
      orderInt: data.orderInt,
    );
  }

  static Future<Medication?> byUid(String uid) async {
    final MedRow? row = await (appDatabase.select(
      appDatabase.meds,
    )..where((t) => t.uid.equals(uid))).getSingleOrNull();

    return row == null ? null : fromRow(row);
  }

  /// All medications, including soft-deleted ones. Used internally to rebuild
  /// event joins; callers that display lists should use [getAll].
  static Future<Map<String, Medication>> allByUid() async {
    final List<MedRow> rows = await appDatabase.select(appDatabase.meds).get();

    return Map.fromEntries(rows.map((row) => MapEntry(row.uid, fromRow(row))));
  }

  /// Active medications in list order (mirrors the old
  /// `selectAll("meds", where: "active = 1", orderBy: "order_int asc")`).
  static Future<List<Medication>> getAll() async {
    final List<MedRow> rows =
        await (appDatabase.select(appDatabase.meds)
              ..where((t) => t.active.equals(1))
              ..orderBy([(t) => OrderingTerm(expression: t.orderInt)]))
            .get();

    return rows.map(fromRow).toList();
  }

  /// Streams active medications in list order, re-emitting after any write to
  /// the meds table. Mirrors [getAll] so widgets can drop their local copies.
  static Stream<List<Medication>> watchActive() {
    return (appDatabase.select(appDatabase.meds)
          ..where((t) => t.active.equals(1))
          ..orderBy([(t) => OrderingTerm(expression: t.orderInt)]))
        .watch()
        .map((List<MedRow> rows) => rows.map(fromRow).toList());
  }

  /// Smallest unused `order_int` among active medications. The old app used
  /// `last_insert_rowid()`; this keeps positions strictly growing while being
  /// readable from the typed API. The medications table is tiny, so the max
  /// is computed client-side instead of through an aggregate query.
  static Future<int> nextOrderInt() async {
    final List<MedRow> rows = await (appDatabase.select(
      appDatabase.meds,
    )..where((t) => t.active.equals(1))).get();

    int maxOrderInt = -1;
    for (final MedRow row in rows) {
      if (row.orderInt > maxOrderInt) {
        maxOrderInt = row.orderInt;
      }
    }

    return maxOrderInt + 1;
  }

  /// Inserts a new medication and returns it with its primary key filled in.
  static Future<Medication> insert(Medication med) async {
    await appDatabase
        .into(appDatabase.meds)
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
            orderInt: med.orderInt,
          ),
        );

    // Autoincrement primary key is only known after the INSERT.
    final MedRow? row = await (appDatabase.select(
      appDatabase.meds,
    )..where((t) => t.uid.equals(med.uid))).getSingleOrNull();

    return row == null ? med : fromRow(row);
  }

  /// Updates the editable fields of an already-inserted medication. List
  /// position and soft-delete state are intentionally never clobbered here.
  static Future<void> update(Medication med) async {
    await (appDatabase.update(
      appDatabase.meds,
    )..where((t) => t.id.equals(med.id!))).write(
      MedCompanion(
        name: Value(med.name),
        dose: Value(med.dose),
        unit: Value(med.unit.string),
        notes: Value(med.notes),
        color: Value(med.color),
      ),
    );
  }

  /// Toggles [favorite] on the medication identified by its uid.
  static Future<void> toggleFavorite(String uid, bool favorite) async {
    await (appDatabase.update(appDatabase.meds)
          ..where((t) => t.uid.equals(uid)))
        .write(MedCompanion(favorite: Value(favorite ? 1 : 0)));
  }

  /// Soft-deletes a medication: event history is preserved, but the med
  /// leaves all lists and cannot be picked in reminders anymore.
  static Future<void> deactivate(String uid) async {
    await (appDatabase.update(
      appDatabase.meds,
    )..where((t) => t.uid.equals(uid))).write(MedCompanion(active: Value(0)));
  }

  /// Persists a new list order after reordering in the UI.
  static Future<void> reorder(List<Medication> meds) async {
    await appDatabase.transaction(() async {
      for (int i = 0; i < meds.length; i++) {
        await (appDatabase.update(appDatabase.meds)
              ..where((t) => t.uid.equals(meds[i].uid)))
            .write(MedCompanion(orderInt: Value(i)));
      }
    });
  }
}

/// Event persistence. Reads join events with their medication so callers never
/// have to re-fetch it (both datasets are small; the join is done in memory).
/// Rows referencing an unknown medication uid are dropped, mirroring the old
/// `INNER JOIN`; legacy rows with a NULL `date` are skipped like the old
/// `Utils.createEvents` did.
abstract final class EventRepository {
  /// Maps a joined (event, medication) pair to a domain event, or `null` when
  /// the row is unusable (missing date).
  static MedEvent? fromJoin(EventRow event, Medication medication) {
    if (event.date == null) {
      return null;
    }

    // Legacy releases sometimes stored the quantity as TEXT; tolerate both.
    final Object? rawQuantity = event.quantity;
    final int quantity = rawQuantity is int
        ? rawQuantity
        : int.parse(rawQuantity.toString());

    return MedEvent(
      medication,
      quantity,
      DateTime.parse(event.date!),
      event.reason,
      id: event.id,
    );
  }

  /// All events joined with their medication, in chronological order.
  static Future<List<MedEvent>> getAllWithMedication() async {
    final List<MedEvent> events = List<MedEvent>.of(await _getJoined());
    events.sort((a, b) => a.datetime.compareTo(b.datetime));
    return events;
  }

  /// Streams the events whose date falls within [from]..[to] (both bounds
  /// included), each joined with its medication and ordered chronologically
  /// by the database.
  ///
  /// The window is applied in SQL through the ISO-8601 TEXT column: the
  /// lexicographic order of those strings is identical to the chronological
  /// order of the datetimes (same comparison as the legacy `BETWEEN`), so
  /// rows arrive pre-sorted and only the window is re-read on every write —
  /// the total history size never leaks into consumers. Rows still go
  /// through [fromJoin], keeping the legacy tolerance (NULL dates skipped,
  /// TEXT quantities parsed) and the INNER JOIN drop of events whose
  /// medication no longer exists.
  static Stream<List<MedEvent>> watchEventsBetween(
    DateTime from,
    DateTime to,
  ) {
    final JoinedSelectStatement<HasResultSet, dynamic> query = appDatabase
        .select(appDatabase.events)
        .join(<Join>[
          innerJoin(
            appDatabase.meds,
            appDatabase.meds.uid.equalsExp(appDatabase.events.medUid),
          ),
        ])
      ..where(
        appDatabase.events.date.isBiggerOrEqualValue(
          from.toIso8601String(),
        ) &
        appDatabase.events.date.isSmallerOrEqualValue(to.toIso8601String()),
      )
      ..orderBy([OrderingTerm(expression: appDatabase.events.date)]);

    return query.watch().map((List<TypedResult> rows) {
      final List<MedEvent> events = <MedEvent>[];

      for (final TypedResult row in rows) {
        final EventRow event = row.readTable(appDatabase.events);
        final Medication medication = MedRepository.fromRow(
          row.readTable(appDatabase.meds),
        );

        final MedEvent? parsed = fromJoin(event, medication);
        if (parsed != null) {
          events.add(parsed);
        }
      }

      return events;
    });
  }

  /// Streams the most recently recorded event (optionally restricted to
  /// favorite medications), mirroring `ORDER BY date DESC LIMIT 1`. Drift
  /// re-runs the query after every write to `events` or `meds` and emits the
  /// new top row, so consumers never re-read the whole history. `null` means
  /// no usable event: empty table, or only rows [fromJoin] rejects (missing
  /// date/medication — SQLite sorts NULL dates last in DESC, so a dated row
  /// always wins the LIMIT when one exists).
  static Stream<MedEvent?> watchLatest({bool isFavorite = false}) {
    final JoinedSelectStatement<HasResultSet, dynamic> query = appDatabase
        .select(appDatabase.events)
        .join(<Join>[
          innerJoin(
            appDatabase.meds,
            appDatabase.meds.uid.equalsExp(appDatabase.events.medUid),
          ),
        ]);

    if (isFavorite) {
      query.where(appDatabase.meds.favorite.equals(1));
    }
    query
      ..orderBy([OrderingTerm.desc(appDatabase.events.date)])
      ..limit(1);

    return query.watch().map((List<TypedResult> rows) {
      if (rows.isEmpty) {
        return null;
      }
      final TypedResult row = rows.first;
      return fromJoin(
        row.readTable(appDatabase.events),
        MedRepository.fromRow(row.readTable(appDatabase.meds)),
      );
    });
  }

  /// Streams the oldest and newest stored event dates, computed in SQL
  /// (`MIN`/`MAX` over the ISO-8601 TEXT column) so consumers can populate
  /// year selectors without loading the whole event history. Emits `null`
  /// while the table holds no dated row (empty table, or only legacy rows
  /// with a NULL date).
  static Stream<EventDateRange?> watchDateRange() {
    final Selectable<QueryRow> query = appDatabase.customSelect(
      'SELECT MIN(date) AS oldest, MAX(date) AS newest FROM events',
      readsFrom: {appDatabase.events},
    );

    // MIN/MAX without GROUP BY always returns exactly one row.
    return query.watch().map((List<QueryRow> rows) {
      final String? oldest = rows.first.data['oldest'] as String?;
      final String? newest = rows.first.data['newest'] as String?;
      if (oldest == null || newest == null) {
        return null;
      }
      return EventDateRange(DateTime.parse(oldest), DateTime.parse(newest));
    });
  }

  static Future<void> insert(MedEvent event) async {
    await appDatabase
        .into(appDatabase.events)
        .insert(
          EventCompanion.insert(
            date: Value(event.datetime.toIso8601String()),
            quantity: Value(event.quantity),
            reason: Value(event.reason),
            medUid: Value(event.medication.uid),
          ),
        );
  }

  /// Rewrites the event row identified by its primary key. Legacy rows that
  /// were never re-inserted (no known id) fall back to the old
  /// (date, medication) match so edits keep working on pre-refactor data.
  static Future<void> update(MedEvent event) async {
    final EventCompanion values = EventCompanion(
      date: Value(event.datetime.toIso8601String()),
      quantity: Value(event.quantity),
      reason: Value(event.reason),
      medUid: Value(event.medication.uid),
    );

    if (event.id != null) {
      await (appDatabase.update(
        appDatabase.events,
      )..where((t) => t.id.equals(event.id!))).write(values);
      return;
    }

    await (appDatabase.update(appDatabase.events)..where(
          (t) =>
              t.date.equals(event.datetime.toIso8601String()) &
              t.medUid.equals(event.medication.uid),
        ))
        .write(values);
  }

  /// Deletes the event row identified by its primary key, with the same
  /// legacy fallback as [update].
  static Future<void> delete(MedEvent event) async {
    if (event.id != null) {
      await (appDatabase.delete(
        appDatabase.events,
      )..where((t) => t.id.equals(event.id!))).go();
      return;
    }

    await (appDatabase.delete(appDatabase.events)..where(
          (t) =>
              t.date.equals(event.datetime.toIso8601String()) &
              t.medUid.equals(event.medication.uid),
        ))
        .go();
  }

  static Future<List<MedEvent>> _getJoined() async {
    final List<EventRow> rows = await appDatabase
        .select(appDatabase.events)
        .get();
    return _joinRows(rows);
  }

  /// Loads every medication once, then maps event rows to typed events. Rows
  /// without a matching medication are dropped (old INNER JOIN semantics).
  static Future<List<MedEvent>> _joinRows(List<EventRow> rows) async {
    if (rows.isEmpty) {
      return <MedEvent>[];
    }

    final Map<String, Medication> medications = await MedRepository.allByUid();
    final List<MedEvent> events = <MedEvent>[];

    for (final EventRow row in rows) {
      final Medication? medication = medications[row.medUid];
      if (medication == null) {
        continue;
      }

      final MedEvent? event = fromJoin(row, medication);
      if (event != null) {
        events.add(event);
      }
    }

    return events;
  }
}

/// Mood persistence.
abstract final class MoodRepository {
  static MoodEvent fromRow(MoodRow data) {
    return MoodEvent(
      Mood.values.firstWhere((mood) => mood.value == data.moodInt),
      DateTime.parse(data.date!),
      id: data.id,
    );
  }

  static Future<List<MoodEvent>> getAll() async {
    final List<MoodRow> rows = await (appDatabase.select(
      appDatabase.moods,
    )..orderBy([(t) => OrderingTerm(expression: t.date)])).get();

    return rows.map(fromRow).toList();
  }

  /// Streams all moods ordered by date, re-emitting after any write.
  static Stream<List<MoodEvent>> watchAll() {
    return (appDatabase.select(appDatabase.moods)
          ..orderBy([(t) => OrderingTerm(expression: t.date)]))
        .watch()
        .map((List<MoodRow> rows) => rows.map(fromRow).toList());
  }

  static Future<void> insert(MoodEvent mood) async {
    await appDatabase
        .into(appDatabase.moods)
        .insert(
          MoodCompanion.insert(
            moodInt: Value(mood.mood.value),
            mood: Value(mood.mood.string),
            date: Value(mood.datetime.toIso8601String()),
          ),
        );
  }
}

/// Alarm persistence. The previous app kept reminders in two places at once
/// (this table plus a JSON file written by `FileHandler`); the database is now
/// the single source of truth.
abstract final class ReminderRepository {
  static Reminder fromRow(ReminderRow data) {
    // Tolerant parsing: current rows store a JSON list of day keys, but
    // legacy (v2.1.0) installs also carry a JSON object like
    // {"mon": true, ...} — Day.parseDays absorbs both instead of crashing.
    final List<String> days = Day.parseDays(data.days);

    return Reminder(
      id: data.id,
      enabled: data.enabled != 0,
      recurrent: data.recurrent != 0,
      time: DateTime.parse(data.time!),
      days: days,
      medUid: data.medUid,
    );
  }

  static Future<List<Reminder>> getAll() async {
    final List<ReminderRow> rows = await appDatabase
        .select(appDatabase.reminders)
        .get();

    return rows.map(fromRow).toList();
  }

  /// Streams every reminder, re-emitting after any write.
  static Stream<List<Reminder>> watchAll() {
    return appDatabase
        .select(appDatabase.reminders)
        .watch()
        .map((List<ReminderRow> rows) => rows.map(fromRow).toList());
  }

  /// Inserts a new reminder and returns it with its primary key filled in.
  /// The id is needed right after creation to schedule the notification and
  /// later to cancel/track it, but drift's typed `insert()` only reports how
  /// many rows were written — so read back the autoincrement via sqlite's
  /// `last_insert_rowid()` inside the same transaction (the connection is a
  /// single NativeDatabase/sqlite3 handle, see app_database.dart).
  static Future<Reminder> insert(Reminder reminder) async {
    final Reminder inserted = await appDatabase.transaction(() async {
      await appDatabase
          .into(appDatabase.reminders)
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

      final QueryRow idRow = await appDatabase
          .customSelect('SELECT last_insert_rowid() AS id')
          .getSingle();

      return reminder.copyWith(id: idRow.data['id'] as int);
    });

    return inserted;
  }

  /// Rewrites the reminder identified by its primary key (used for toggling
  /// [Reminder.enabled] and one-shot rescheduling of expired alarms).
  static Future<void> update(Reminder reminder) async {
    await (appDatabase.update(
      appDatabase.reminders,
    )..where((t) => t.id.equals(reminder.id!))).write(
      ReminderCompanion(
        enabled: Value(reminder.enabled ? 1 : 0),
        recurrent: Value(reminder.recurrent ? 1 : 0),
        time: Value(reminder.time.toIso8601String()),
        days: reminder.days.isEmpty
            ? const Value.absent()
            : Value(jsonEncode(reminder.days)),
        medUid: Value(reminder.medUid),
      ),
    );
  }

  static Future<void> delete(int id) async {
    await (appDatabase.delete(
      appDatabase.reminders,
    )..where((t) => t.id.equals(id))).go();
  }
}

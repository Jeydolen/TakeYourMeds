import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Medications prescribed to the user.
///
/// Columns mirror exactly the schema created by previous (sqflite) releases,
/// including nullability, so existing database files open without migration.
@DataClassName('MedRow', companion: 'MedCompanion')
class Meds extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// UUID v4 generated on first insert. Other tables reference it, but the
  /// column intentionally has no UNIQUE constraint (as in previous releases)
  /// to stay schema-compatible with existing installs.
  TextColumn get uid => text()();

  TextColumn get name => text()();

  /// Prescribed dose. Stored as REAL so fractional amounts (e.g. 2.5 mg)
  /// survive round-trips; legacy INTEGER values migrate transparently.
  RealColumn get dose => real()();
  TextColumn get unit => text()();
  TextColumn get notes => text().nullable()();

  /// ARGB32 color chosen in the add-med form. Previous releases stored `-1`
  /// for "no custom color"; [MedRepository] normalizes that to `null`.
  IntColumn get color => integer().nullable()();

  /// Stored as INTEGER 0/1 to remain compatible with legacy rows.
  IntColumn get favorite => integer().withDefault(const Constant(0))();

  /// Soft-delete flag: inactive meds keep their event history but leave the
  /// med lists (see [MedRepository.deactivate]).
  IntColumn get active => integer().withDefault(const Constant(1))();

  /// Position in the med list, kept in sync with UI order.
  IntColumn get orderInt => integer()();
}

/// Every time a dose was taken.
@DataClassName('EventRow', companion: 'EventCompanion')
class Events extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// ISO-8601 datetime of the ingestion. Kept as TEXT (like previous releases)
  /// and nullable so that legacy rows with a missing date stay readable while
  /// being filtered out by [EventRepository].
  TextColumn get date => text().nullable()();

  IntColumn get quantity => integer().nullable()();
  TextColumn get reason => text().nullable()();

  /// References [Meds.uid]; declared for schema parity only — enforcement was
  /// already off in previous releases (the referenced column is not unique).
  TextColumn get medUid => text().nullable().references(Meds, #uid)();
}

/// Mood logs. `mood_int` holds the [Mood](package:take_your_meds/common/enums/mood.dart)
/// value; the human-readable `mood` label is denormalized in previous releases
/// and is still maintained here for backward-compatible exports.
@DataClassName('MoodRow', companion: 'MoodCompanion')
class Moods extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get moodInt => integer().nullable()();
  TextColumn get mood => text().nullable()();

  /// ISO-8601 datetime of the log (column is named `date` for parity).
  TextColumn get date => text().nullable()();
}

/// Alarm schedules.
@DataClassName('ReminderRow', companion: 'ReminderCompanion')
class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// INTEGER 0/1 (legacy-compatible) — mapped to `bool` by [ReminderRepository].
  IntColumn get enabled => integer().withDefault(const Constant(0))();
  IntColumn get recurrent => integer().withDefault(const Constant(0))();

  /// ISO-8601 datetime (date + time), as written by previous releases.
  TextColumn get time => text().nullable()();

  /// JSON array of day keys ("mon", "tue", ...) — `null` when not recurrent.
  TextColumn get days => text().nullable()();

  TextColumn get medUid => text().nullable().references(Meds, #uid)();
}

/// Drift database for TakeYourMeds.
///
/// Replaces the hand-written sqflite wrapper (`lib/common/database.dart`)
/// that pages used to drive with raw table names and maps. All data access
/// now goes through typed repositories (see `lib/data/repositories.dart`) on
/// top of this generated connection.
@DriftDatabase(tables: [Meds, Events, Moods, Reminders])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Version 2 turns `meds.dose` from INTEGER into REAL for decimal doses.
  @override
  int get schemaVersion => 2;

  /// Reconciles database files created before this refactor. Those installs
  /// never went through drift-compatible versioning (`user_version = 0`), so
  /// an upgrade is reported even though the tables already exist and hold
  /// user data. Mirrors the old sqflite `_onUpgrade`: create missing tables,
  /// never drop or modify existing rows.
  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, fromVersion, toVersion) async {
          if (fromVersion < 1) {
            await migrator.createAll();
          }
          if (fromVersion < 2) {
            // Rebuild `meds` with the REAL dose column and copy every row
            // across; SQLite converts the old INTEGER values to REAL.
            await migrator.alterTable(TableMigration(meds));
          }
        },
      );
}

/// Opens (or reuses) the app database at `<documents>/take_your_meds.db`.
///
/// The file path is intentionally identical to previous releases so that all
/// user data is preserved. Failures are logged here and surfaced through
/// [isDatabaseAvailable], letting the app start in a degraded state instead
/// of crashing during startup — same contract as before.
final AppDatabase appDatabase = AppDatabase(_openConnection());

bool _available = false;

/// Whether the database connection is usable. Widgets that query eagerly (e.g.
/// home screen widgets) check this before touching the repository.
bool get isDatabaseAvailable => _available;

Future<File> _dbFile() async {
  final directory = await getApplicationDocumentsDirectory();
  return File(p.join(directory.path, 'take_your_meds.db'));
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final file = await _dbFile();
    // NativeDatabase talks directly to sqlite3 (via sqlite3_flutter_libs),
    // the same engine sqflite used under the hood — no file format change.
    return NativeDatabase(file);
  });
}

/// Warms up the connection and records availability, mirroring the old
/// `DatabaseHandler.open()`. Awaited from `main()` before the first frame.
Future<void> initAppDatabase() async {
  try {
    await appDatabase.customStatement('SELECT 1');
    _available = true;
  } catch (error) {
    debugPrint("Failed to initialize database: $error");
    _available = false;
  }
}
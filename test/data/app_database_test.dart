import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:take_your_meds/common/reminder.dart';
import 'package:take_your_meds/data/app_database.dart';
import 'package:take_your_meds/data/repositories.dart';

/// Schema written by releases before decimal dose support (version 1), with
/// `meds.dose` stored as INTEGER.
const List<String> _legacySchema = <String>[
  'CREATE TABLE meds ('
      'id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
      'uid TEXT NOT NULL, '
      'name TEXT NOT NULL, '
      'dose INTEGER NOT NULL, '
      'unit TEXT NOT NULL, '
      'notes TEXT NULL, '
      'color INTEGER NULL, '
      'favorite INTEGER NOT NULL DEFAULT 0, '
      'active INTEGER NOT NULL DEFAULT 1, '
      'order_int INTEGER NOT NULL)',
  'CREATE TABLE events ('
      'id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
      'date TEXT NULL, '
      'quantity INTEGER NULL, '
      'reason TEXT NULL, '
      'med_uid TEXT NULL REFERENCES meds (uid))',
  'CREATE TABLE moods ('
      'id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
      'mood_int INTEGER NULL, '
      'mood TEXT NULL, '
      'date TEXT NULL)',
  'CREATE TABLE reminders ('
      'id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
      'enabled INTEGER NOT NULL DEFAULT 0, '
      'recurrent INTEGER NOT NULL DEFAULT 0, '
      'time TEXT NULL, '
      'days TEXT NULL, '
      'med_uid TEXT NULL REFERENCES meds (uid))',
];

Future<AppDatabase> _openLegacyDatabase(int userVersion) async {
  final NativeDatabase executor = NativeDatabase.memory(
    setup: (db) {
      for (final String statement in _legacySchema) {
        db.execute(statement);
      }
      db.execute(
        "INSERT INTO meds (uid, name, dose, unit, notes, color, favorite, "
        "active, order_int) VALUES "
        "('uid-1', 'Aspirine', 500, 'mg', '/', NULL, 0, 1, 0)",
      );
      db.execute(
        "INSERT INTO events (date, quantity, reason, med_uid) VALUES "
        "('2026-12-20T08:00:00.000', 2, 'pain', 'uid-1')",
      );
      db.execute('PRAGMA user_version = $userVersion');
    },
  );
  final AppDatabase database = AppDatabase(executor);
  addTearDown(database.close);
  return database;
}

void main() {
  test('fresh database stores decimal doses as REAL', () async {
    final AppDatabase database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    expect(database.schemaVersion, 2);

    await database
        .into(database.meds)
        .insert(
          MedCompanion.insert(
            uid: 'uid-1',
            name: 'Ibuprofène',
            dose: 2.5,
            unit: 'mg',
            orderInt: 0,
          ),
        );

    final MedRow row = await database.select(database.meds).getSingle();
    expect(row.dose, 2.5);
    expect(MedRepository.fromRow(row).formattedDose, '2.5');

    final String storageType =
        (await database
                .customSelect("SELECT typeof(dose) AS t FROM meds")
                .getSingle())
            .read<String>('t');
    expect(storageType, 'real');
  });

  for (final int userVersion in <int>[0, 1]) {
    test(
      'migrates legacy user_version=$userVersion data and accepts decimals',
      () async {
        final AppDatabase database = await _openLegacyDatabase(userVersion);

        final List<MedRow> rows = await database.select(database.meds).get();
        expect(rows, hasLength(1));
        expect(rows.single.dose, 500.0);
        expect(MedRepository.fromRow(rows.single).formattedDose, '500');

        final List<EventRow> events = await database
            .select(database.events)
            .get();
        expect(events, hasLength(1));
        expect(events.single.medUid, 'uid-1');

        final int version =
            (await database.customSelect('PRAGMA user_version').getSingle())
                .read<int>('user_version');
        expect(version, 2);

        await (database.update(database.meds)
              ..where((table) => table.uid.equals('uid-1')))
            .write(const MedCompanion(dose: Value(2.5)));

        final MedRow updated = await (database.select(
          database.meds,
        )..where((table) => table.uid.equals('uid-1'))).getSingle();
        expect(updated.dose, 2.5);
        expect(MedRepository.fromRow(updated).formattedDose, '2.5');

        await database
            .into(database.meds)
            .insert(
              MedCompanion.insert(
                uid: 'uid-2',
                name: 'Doliprane',
                dose: 0.125,
                unit: 'mg',
                orderInt: 1,
              ),
            );

        final MedRow inserted = await (database.select(
          database.meds,
        )..where((table) => table.uid.equals('uid-2'))).getSingle();
        expect(inserted.dose, 0.125);
      },
    );
  }

  test('legacy object-form reminder days are tolerated when reading', () {
    // v2.1.0 stored days as a JSON object of active day flags. Reading such
    // rows must not crash: the object is absorbed into canonical day keys.
    final ReminderRow row = ReminderRow(
      id: 1,
      enabled: 1,
      recurrent: 1,
      time: '2024-01-15T08:00:00.000',
      days: '{"mon":true,"wed":true,"sun":false}',
      medUid: 'uid-1',
    );

    final Reminder reminder = ReminderRepository.fromRow(row);
    expect(reminder.days, <String>['mon', 'wed']);
    expect(reminder.enabled, isTrue);
    expect(reminder.recurrent, isTrue);
    expect(reminder.time, DateTime(2024, 1, 15, 8));
  });

  test('current list-form reminder days are still parsed', () {
    final ReminderRow row = ReminderRow(
      id: 2,
      enabled: 1,
      recurrent: 0,
      time: '2024-01-16T20:00:00.000',
      days: '["mon","wed"]',
      medUid: null,
    );

    final Reminder reminder = ReminderRepository.fromRow(row);
    expect(reminder.days, <String>['mon', 'wed']);
    expect(reminder.medUid, null); // drift's `isNull` shadows matcher's
  });
}

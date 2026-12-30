import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:take_your_meds/common/data_importer.dart';
import 'package:take_your_meds/common/enums/mood.dart';
import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/med_event.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/mood_event.dart';
import 'package:take_your_meds/common/reminder.dart';
import 'package:take_your_meds/data/app_database.dart';

/// Full v3.0.0 export document: the shape written by the current export
/// option (domain objects via `toJson()`). Events flatten their medication
/// fields and carry `iso8601_date`; moods carry `mood`/`mood_string`.
const Map<String, dynamic> v3Document = <String, dynamic>{
  'meds': <Map<String, dynamic>>[
    <String, dynamic>{
      'name': 'Ibuprofen',
      'dose': 500,
      'unit': 'mg',
      'notes': 'after meals',
      'uid': 'uid-1',
      'color': -1,
      'favorite': 1,
      'active': 1,
      'order_int': 0,
    },
    <String, dynamic>{
      'name': 'Aspirin',
      'dose': 2.5,
      'unit': 'mg',
      'notes': '',
      'uid': 'uid-2',
      'favorite': 0,
      'active': 1,
      'order_int': 1,
    },
  ],
  'events': <Map<String, dynamic>>[
    <String, dynamic>{
      // Flattened medication fields, as MedEvent.toJson() writes them.
      'name': 'Ibuprofen',
      'dose': 500,
      'unit': 'mg',
      'notes': 'after meals',
      'uid': 'uid-1',
      'favorite': 1,
      'active': 1,
      'order_int': 0,
      // Localized fields: must be ignored in favor of iso8601_date.
      'time': '08:30',
      'date': '15/01/2024',
      'iso8601_date': '2024-01-15T08:30:00.000',
      'quantity': 1,
      'reason': null,
    },
  ],
  'moods': <Map<String, dynamic>>[
    <String, dynamic>{
      'date': '15/01/2024',
      'time': '09:00',
      'iso8601_date': '2024-01-15T09:00:00.000',
      'mood': 1,
      'mood_string': 'good',
    },
  ],
  'reminders': <Map<String, dynamic>>[
    <String, dynamic>{
      'enabled': 1,
      'recurrent': 1,
      'time': '2024-01-15T08:00:00.000',
      'days': '["mon","wed","sun"]',
      'med_uid': 'uid-1',
    },
    <String, dynamic>{
      'enabled': 1,
      'recurrent': 0,
      'time': '2024-01-16T20:00:00.000',
      'days': null,
      'med_uid': null,
    },
  ],
};

/// Raw SQLite row dump of a v2.1.0 install: events reference their med with
/// `med_uid`, moods store `mood_int` + the localized label in `mood`, and
/// dates are ISO-8601 strings.
const Map<String, dynamic> v21Document = <String, dynamic>{
  'meds': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 1,
      'uid': 'uid-1',
      'name': 'Ibuprofen',
      'dose': 500,
      'unit': 'mg',
      'notes': 'after meals',
      'color': -1,
      'favorite': 1,
      'active': 1,
      'order_int': 0,
    },
    <String, dynamic>{
      'id': 2,
      'uid': 'uid-2',
      'name': 'Aspirin',
      'dose': 2,
      'unit': 'mg',
      'notes': null,
      'color': null,
      'favorite': 0,
      'active': 0,
      'order_int': 1,
    },
  ],
  'events': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 10,
      'date': '2024-01-15T08:30:00.000',
      'quantity': 1,
      'reason': null,
      'med_uid': 'uid-1',
    },
  ],
  'moods': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 20,
      'mood_int': 1,
      'mood': 'Good',
      'date': '2024-01-15T09:00:00.000',
    },
  ],
  'reminders': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 30,
      'enabled': 1,
      'recurrent': 1,
      'time': '2024-01-15T08:00:00.000',
      // v2.1.0 stored days as a JSON object of active day flags.
      'days': '{"mon":true,"wed":true,"sun":false}',
      'med_uid': 'uid-1',
    },
  ],
};

AppDatabase _newDatabase() {
  final AppDatabase database = AppDatabase(NativeDatabase.memory());
  addTearDown(database.close);
  return database;
}

void main() {
  group('format detection', () {
    test('v3 document is detected through iso8601_date / mood_string', () {
      expect(DataImporter.parse(v3Document).format, ImportFileFormat.v3);
    });

    test('v2.1.0 document is detected through med_uid / mood_int', () {
      expect(DataImporter.parse(v21Document).format, ImportFileFormat.v21);
    });

    test('moods alone still discriminate the format', () {
      final ParsedData v3 = DataImporter.parse(<String, dynamic>{
        'moods': <Map<String, dynamic>>[
          {
            'iso8601_date': '2024-01-15T09:00:00.000',
            'mood': 1,
            'mood_string': 'good',
          },
        ],
      });
      expect(v3.format, ImportFileFormat.v3);

      final ParsedData v21 = DataImporter.parse(<String, dynamic>{
        'moods': <Map<String, dynamic>>[
          {'mood_int': 1, 'mood': 'Good', 'date': '2024-01-15T09:00:00.000'},
        ],
      });
      expect(v21.format, ImportFileFormat.v21);
    });

    test('meds-only or empty documents default to v3', () {
      expect(
        DataImporter.parse(<String, dynamic>{
          'meds': <Map<String, dynamic>>[],
        }).format,
        ImportFileFormat.v3,
      );
      expect(
        DataImporter.parse(<String, dynamic>{
          'meds': <Map<String, dynamic>>[],
          'events': <Map<String, dynamic>>[],
          'moods': <Map<String, dynamic>>[],
          'reminders': <Map<String, dynamic>>[],
        }).format,
        ImportFileFormat.v3,
      );
    });
  });

  group('parsing', () {
    test('v3 medications are normalized to domain objects', () {
      final ParsedData data = DataImporter.parse(v3Document);

      expect(data.meds, hasLength(2));
      final Medication first = data.meds.first;
      expect(first.name, 'Ibuprofen');
      expect(first.dose, 500);
      expect(first.unit, Unit.mg);
      expect(first.notes, 'after meals');
      expect(first.uid, 'uid-1');
      // Legacy "-1" color marker is normalized to null.
      expect(first.color, isNull);
      expect(first.favorite, isTrue);
      expect(first.active, isTrue);
      expect(first.orderInt, 0);
    });

    test('v2.1.0 medications are normalized to domain objects', () {
      final ParsedData data = DataImporter.parse(v21Document);

      expect(data.meds, hasLength(2));
      final Medication second = data.meds[1];
      expect(second.name, 'Aspirin');
      expect(second.dose, 2);
      expect(second.notes, ''); // NULL notes become an empty string
      expect(second.uid, 'uid-2');
      expect(second.active, isFalse); // active = 0
    });

    test('v3 events use iso8601_date and ignore localized date/time', () {
      final ParsedData data = DataImporter.parse(v3Document);

      expect(data.events, hasLength(1));
      final ParsedEvent event = data.events.first;
      expect(event.medUid, 'uid-1');
      expect(event.quantity, 1);
      expect(event.time, DateTime(2024, 1, 15, 8, 30));
      expect(event.reason, isNull);
    });

    test('v2.1.0 events reference their med through med_uid', () {
      final ParsedData data = DataImporter.parse(v21Document);

      expect(data.events, hasLength(1));
      expect(data.events.first.medUid, 'uid-1');
      expect(data.events.first.time, DateTime(2024, 1, 15, 8, 30));
    });

    test('v3 moods carry the Mood enum value', () {
      final ParsedData data = DataImporter.parse(v3Document);

      expect(data.moods, hasLength(1));
      expect(data.moods.first.mood, Mood.good);
      expect(data.moods.first.datetime, DateTime(2024, 1, 15, 9));
    });

    test('v2.1.0 moods carry mood_int and the localized label', () {
      final ParsedData data = DataImporter.parse(v21Document);

      expect(data.moods, hasLength(1));
      expect(data.moods.first.mood, Mood.good);
    });

    test('reminders keep days, med_uid and enabled/recurrent flags', () {
      final ParsedData data = DataImporter.parse(v3Document);

      expect(data.reminders, hasLength(2));
      final Reminder recurrent = data.reminders.first;
      expect(recurrent.enabled, isTrue);
      expect(recurrent.recurrent, isTrue);
      expect(recurrent.days, <String>['mon', 'wed', 'sun']);
      expect(recurrent.medUid, 'uid-1');

      final Reminder single = data.reminders[1];
      expect(single.recurrent, isFalse);
      expect(single.days, isEmpty);
      expect(single.medUid, isNull);
    });

    test('unknown day keys are filtered out instead of crashing', () {
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'reminders': <Map<String, dynamic>>[
          {
            'enabled': 1,
            'recurrent': 1,
            'time': '2024-01-15T08:00:00.000',
            'days': '["mon","xyz","tue"]',
            'med_uid': null,
          },
        ],
      });

      expect(data.reminders.first.days, <String>['mon', 'tue']);
    });

    test('v2.1.0 object-form days are parsed into canonical keys', () {
      // v2.1.0 stored days as a JSON object of active flags.
      final ParsedData data = DataImporter.parse(v21Document);

      expect(data.reminders.single.days, <String>['mon', 'wed']);
    });

    test('decoded day lists, case, duplicates and junk are normalized', () {
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'reminders': <Map<String, dynamic>>[
          {
            'enabled': 1,
            'recurrent': 1,
            'time': '2024-01-15T08:00:00.000',
            // An actual array (not a string), mixed case, duplicates and
            // unknown keys: all must collapse to canonical unique keys.
            'days': <dynamic>['MON', 'tue', 'mon', 'xyz', 'TUE'],
            'med_uid': null,
          },
          {
            'enabled': 1,
            'recurrent': 1,
            'time': '2024-01-16T08:00:00.000',
            'days': 'not json at all', // unparseable: empty, no crash
            'med_uid': null,
          },
        ],
      });

      expect(data.reminders.first.days, <String>['mon', 'tue']);
      expect(data.reminders.last.days, isEmpty);
    });

    test('invalid documents raise ImportFormatException', () {
      expect(
        () => DataImporter.parse('not a map'),
        throwsA(isA<ImportFormatException>()),
      );
      expect(
        () => DataImporter.parse(<String, dynamic>{}),
        throwsA(isA<ImportFormatException>()),
      );
      expect(
        () =>
            DataImporter.parse(<String, dynamic>{'unknown_table': <dynamic>[]}),
        throwsA(isA<ImportFormatException>()),
      );

      // A table that is present but not a list is corrupted/truncated
      // data: a clean ImportFormatException, not an uncaught TypeError.
      expect(
        () => DataImporter.parse(<String, dynamic>{'meds': 'oups'}),
        throwsA(isA<ImportFormatException>()),
      );
      expect(
        () => DataImporter.parse(<String, dynamic>{
          'events': <String, dynamic>{},
        }),
        throwsA(isA<ImportFormatException>()),
      );
    });

    test('unreadable rows are skipped and counted, not fatal', () {
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'meds': <dynamic>[
          {'name': '', 'dose': 1, 'uid': 'a'}, // no name
          {'name': 'Ok', 'dose': 1, 'uid': 'b'},
          {'name': 'Bad dose', 'dose': -3, 'uid': 'c'}, // negative dose
          'not a map',
        ],
        'events': <Map<String, dynamic>>[
          {'uid': 'b', 'iso8601_date': 'not a date', 'quantity': 1},
        ],
        'moods': <Map<String, dynamic>>[
          {
            'iso8601_date': '2024-01-15T09:00:00.000',
            'mood': 999,
            'mood_string': 'none',
          },
        ],
      });

      expect(data.meds, hasLength(1));
      expect(data.events, isEmpty);
      expect(data.moods, isEmpty);
      // 3 bad med rows + 1 event with an unparseable date + 1 "none" mood.
      expect(data.skipped, 5);
    });
  });

  group('tolerant parsing', () {
    test('dose accepts strings, integers and decimals', () {
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'meds': <Map<String, dynamic>>[
          {'name': 'A', 'dose': '2,5', 'uid': 'a'}, // comma separator
          {'name': 'B', 'dose': '3', 'uid': 'b'}, // numeric string
          {'name': 'C', 'dose': 4.5, 'uid': 'c'},
        ],
      });

      expect(data.meds.map((Medication m) => m.dose).toList(), <double>[
        2.5,
        3,
        4.5,
      ]);
    });

    test('missing uid is regenerated as a UUID v4', () {
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'meds': <Map<String, dynamic>>[
          {'name': 'A', 'dose': 1},
        ],
      });

      expect(
        data.meds.first.uid,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}'
            r'-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
    });

    test('unknown units fall back to "occur."', () {
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'meds': <Map<String, dynamic>>[
          {'name': 'A', 'dose': 1, 'unit': 'pills', 'uid': 'a'},
        ],
      });

      expect(data.meds.first.unit, Unit.occur);
    });

    test('booleans accept 0/1 ints, native bools and strings', () {
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'meds': <Map<String, dynamic>>[
          {'name': 'A', 'dose': 1, 'favorite': true, 'active': '1', 'uid': 'a'},
          {
            'name': 'B',
            'dose': 1,
            'favorite': '0',
            'uid': 'b',
          }, // active missing
        ],
      });

      expect(data.meds.first.favorite, isTrue);
      expect(data.meds.first.active, isTrue);
      expect(data.meds[1].favorite, isFalse);
      expect(data.meds[1].active, isTrue); // default: active
    });

    test('real colors are kept, -1 and null are not', () {
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'meds': <Map<String, dynamic>>[
          {'name': 'A', 'dose': 1, 'color': -1, 'uid': 'a'},
          {'name': 'B', 'dose': 1, 'uid': 'b'},
          {'name': 'C', 'dose': 1, 'color': -256, 'uid': 'c'},
        ],
      });

      expect(data.meds[0].color, isNull);
      expect(data.meds[1].color, isNull);
      expect(data.meds[2].color, -256);
    });

    test('quantity tolerates TEXT values', () {
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'events': <Map<String, dynamic>>[
          {'med_uid': 'a', 'date': '2024-01-15T08:00:00.000', 'quantity': '2'},
          {
            'med_uid': 'a',
            'date': '2024-01-15T09:00:00.000',
            'quantity': '1.0',
          },
          {'med_uid': 'a', 'date': '2024-01-15T10:00:00.000', 'quantity': null},
        ],
      });

      expect(data.events, hasLength(2));
      expect(data.events.first.quantity, 2);
      expect(data.events[1].quantity, 1);
    });

    test('negative quantities are rejected and counted', () {
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'events': <Map<String, dynamic>>[
          {'med_uid': 'a', 'date': '2024-01-15T08:00:00.000', 'quantity': -2},
          {'med_uid': 'a', 'date': '2024-01-15T09:00:00.000', 'quantity': '-3'},
          {'med_uid': 'a', 'date': '2024-01-15T10:00:00.000', 'quantity': 1},
        ],
      });

      expect(data.events, hasLength(1));
      expect(data.events.single.quantity, 1);
      expect(data.skipped, 2);
    });

    test('a negative order_int is ignored, the med still imports', () {
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'meds': <Map<String, dynamic>>[
          {'name': 'A', 'dose': 1, 'order_int': -5, 'uid': 'a'},
        ],
      });

      expect(data.meds, hasLength(1));
      expect(data.meds.first.orderInt, 0);
    });

    test('mood falls back to the human-readable label', () {
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'moods': <Map<String, dynamic>>[
          {'mood_int': null, 'mood': 'BAD', 'date': '2024-01-15T09:00:00.000'},
        ],
      });

      expect(data.moods.first.mood, Mood.bad);
    });

    test('the "none" mood placeholder is never imported', () {
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'moods': <Map<String, dynamic>>[
          {'mood_int': 999, 'mood': 'none', 'date': '2024-01-15T09:00:00.000'},
          {'mood_int': 42, 'date': '2024-01-15T10:00:00.000'},
        ],
      });

      expect(data.moods, isEmpty);
      expect(data.skipped, 2);
    });
  });

  group('round-trip', () {
    test('a freshly exported document parses back to the same data', () {
      // Build the document exactly like the export option does.
      final Medication med = Medication(
        'Ibuprofen',
        500,
        Unit.mg,
        'after meals',
        'uid-1',
        favorite: true,
      );
      final MedEvent event = MedEvent(
        med,
        1,
        DateTime(2024, 1, 15, 8, 30),
        null,
      );
      final MoodEvent mood = MoodEvent(Mood.good, DateTime(2024, 1, 15, 9));
      final Reminder reminder = Reminder(
        enabled: true,
        recurrent: true,
        time: DateTime(2024, 1, 15, 8),
        days: <String>['mon', 'wed'],
        medUid: 'uid-1',
      );

      final Map<String, dynamic> document = <String, dynamic>{
        'meds': <Map<String, dynamic>>[med.toJson()],
        'events': <Map<String, dynamic>>[event.toJson()],
        'moods': <Map<String, dynamic>>[mood.toJson()],
        'reminders': <Map<String, dynamic>>[reminder.toJson()],
      };

      final ParsedData data = DataImporter.parse(document);
      expect(data.format, ImportFileFormat.v3);
      expect(data.skipped, 0);

      expect(data.meds.single.name, 'Ibuprofen');
      expect(data.meds.single.dose, 500);
      expect(data.meds.single.unit, Unit.mg);
      expect(data.meds.single.notes, 'after meals');
      expect(data.meds.single.uid, 'uid-1');
      expect(data.meds.single.favorite, isTrue);

      expect(data.events.single.medUid, 'uid-1');
      expect(data.events.single.quantity, 1);
      expect(data.events.single.time, DateTime(2024, 1, 15, 8, 30));

      expect(data.moods.single.mood, Mood.good);
      expect(data.moods.single.datetime, DateTime(2024, 1, 15, 9));

      expect(data.reminders.single.recurrent, isTrue);
      expect(data.reminders.single.days, <String>['mon', 'wed']);
      expect(data.reminders.single.medUid, 'uid-1');
    });
  });

  group('merge', () {
    test('new medications are inserted with sequential order', () async {
      final AppDatabase database = _newDatabase();
      final ParsedData data = DataImporter.parse(v3Document);

      final ImportSummary summary = await DataImporter.merge(
        data,
        const ImportSelection(medUids: {'uid-1', 'uid-2'}),
        database,
      );

      expect(summary.meds, 2);
      expect(summary.isEmpty, isFalse);

      final List<MedRow> rows = await database.select(database.meds).get();
      expect(rows, hasLength(2));
      final MedRow ibuprofen = rows.firstWhere((MedRow r) => r.uid == 'uid-1');
      expect(ibuprofen.name, 'Ibuprofen');
      expect(ibuprofen.dose, 500);
      expect(ibuprofen.unit, 'mg');
      expect(ibuprofen.notes, 'after meals');
      expect(ibuprofen.color, isNull); // -1 normalized
      expect(ibuprofen.favorite, 1);
      expect(ibuprofen.active, 1);
      expect(ibuprofen.orderInt, 0);
      // order_int is assigned sequentially on insert.
      final MedRow aspirin = rows.firstWhere((MedRow r) => r.uid == 'uid-2');
      expect(aspirin.orderInt, 1);
    });

    test(
      'an existing medication is upserted on uid, keeping its identity',
      () async {
        final AppDatabase database = _newDatabase();
        await database
            .into(database.meds)
            .insert(
              MedCompanion.insert(
                uid: 'uid-1',
                name: 'Old name',
                dose: 100,
                unit: 'mg',
                orderInt: 7,
                favorite: const Value(1),
                active: const Value(0),
              ),
            );

        final ParsedData data = DataImporter.parse(v3Document);
        final ImportSummary summary = await DataImporter.merge(
          data,
          const ImportSelection(medUids: {'uid-1'}),
          database,
        );

        expect(summary.meds, 1);

        final MedRow row = await database.select(database.meds).getSingle();
        // Editable fields are rewritten...
        expect(row.name, 'Ibuprofen');
        expect(row.dose, 500);
        // ...identity fields are preserved.
        expect(row.favorite, 1);
        expect(row.active, 0);
        expect(row.orderInt, 7);
      },
    );

    test('unselected medications are left untouched', () async {
      final AppDatabase database = _newDatabase();
      final ParsedData data = DataImporter.parse(v3Document);

      final ImportSummary summary = await DataImporter.merge(
        data,
        const ImportSelection(medUids: {'uid-1'}),
        database,
      );

      final List<MedRow> rows = await database.select(database.meds).get();
      expect(rows, hasLength(1));
      expect(rows.single.uid, 'uid-1');
      expect(summary.meds, 1);
    });

    test('re-importing the same document is a data no-op', () async {
      final AppDatabase database = _newDatabase();
      final ParsedData data = DataImporter.parse(v3Document);
      const ImportSelection selection = ImportSelection(
        medUids: {'uid-1', 'uid-2'},
      );

      final ImportSummary first = await DataImporter.merge(
        data,
        selection,
        database,
      );
      expect(first.isEmpty, isFalse);

      final ImportSummary second = await DataImporter.merge(
        data,
        selection,
        database,
      );
      // Everything deduplicates, including the medications: a row that
      // already carries the file's values is not rewritten nor counted.
      expect(second.isEmpty, isTrue);
      expect(second.meds, 0);
      expect(second.events, 0);
      expect(second.moods, 0);
      expect(second.reminders, 0);
      expect(await database.select(database.events).get(), hasLength(1));
      expect(await database.select(database.moods).get(), hasLength(1));
      expect(await database.select(database.reminders).get(), hasLength(2));
    });

    test('deselected medications take their file data with them', () async {
      // uid-1 already exists in the database, but the user deselected it in
      // the dialog: its file events and reminders must be excluded too.
      final AppDatabase database = _newDatabase();
      await database
          .into(database.meds)
          .insert(
            MedCompanion.insert(
              uid: 'uid-1',
              name: 'Ibuprofen',
              dose: 500,
              unit: 'mg',
              orderInt: 0,
            ),
          );

      final ParsedData data = DataImporter.parse(v3Document);
      final ImportSummary summary = await DataImporter.merge(
        data,
        const ImportSelection(medUids: {}), // uid-1 deselected, exists in DB
        database,
      );

      expect(summary.meds, 0);
      // uid-1's event and reminder are excluded despite the med existing.
      expect(summary.skipped, 2);
      expect(await database.select(database.events).get(), isEmpty);
      final List<ReminderRow> rows = await database
          .select(database.reminders)
          .get();
      expect(rows, hasLength(1));
      expect(rows.single.medUid, isNull); // medication-agnostic reminder only
    });

    test('events of an unknown medication are skipped and counted', () async {
      final AppDatabase database = _newDatabase();
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'events': <Map<String, dynamic>>[
          {
            'uid': 'known',
            'iso8601_date': '2024-01-15T08:00:00.000',
            'quantity': 1,
          },
          {
            'uid': 'ghost',
            'iso8601_date': '2024-01-15T09:00:00.000',
            'quantity': 1,
          },
        ],
      });

      final ImportSummary summary = await DataImporter.merge(
        data,
        const ImportSelection(medUids: {'known'}),
        database,
      );

      expect(summary.events, 0); // 'known' is not in the database either
      expect(summary.skipped, greaterThanOrEqualTo(1));
      expect(await database.select(database.events).get(), isEmpty);
    });

    test('a reminder referencing a known medication is imported', () async {
      final AppDatabase database = _newDatabase();
      await database
          .into(database.meds)
          .insert(
            MedCompanion.insert(
              uid: 'uid-1',
              name: 'Ibuprofen',
              dose: 500,
              unit: 'mg',
              orderInt: 0,
            ),
          );

      final ParsedData data = DataImporter.parse(v3Document);
      final ImportSummary summary = await DataImporter.merge(
        data,
        const ImportSelection(medUids: {'uid-1'}),
        database,
      );

      expect(summary.reminders, 2);
      final List<ReminderRow> rows = await database
          .select(database.reminders)
          .get();
      final ReminderRow recurrent = rows.firstWhere(
        (ReminderRow r) => r.medUid == 'uid-1',
      );
      expect(recurrent.enabled, 1);
      expect(recurrent.recurrent, 1);
      expect(recurrent.days, '["mon","wed","sun"]');

      // The medication-agnostic reminder is imported too.
      final ReminderRow single = rows.firstWhere(
        (ReminderRow r) => r.medUid == null,
      );
      expect(single.days, isNull);
    });

    test('an orphan reminder is skipped and counted', () async {
      final AppDatabase database = _newDatabase();
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'reminders': <Map<String, dynamic>>[
          {
            'enabled': 1,
            'recurrent': 0,
            'time': '2024-01-15T08:00:00.000',
            'days': null,
            'med_uid': 'ghost',
          },
        ],
      });

      final ImportSummary summary = await DataImporter.merge(
        data,
        const ImportSelection(medUids: {}),
        database,
      );

      expect(summary.reminders, 0);
      expect(summary.skipped, 1);
      expect(await database.select(database.reminders).get(), isEmpty);
    });

    test('existing database events are not duplicated', () async {
      final AppDatabase database = _newDatabase();
      await database
          .into(database.events)
          .insert(
            EventCompanion.insert(
              date: const Value('2024-01-15T08:30:00.000'),
              quantity: const Value(1),
              medUid: const Value('uid-1'),
            ),
          );
      await database
          .into(database.meds)
          .insert(
            MedCompanion.insert(
              uid: 'uid-1',
              name: 'Ibuprofen',
              dose: 500,
              unit: 'mg',
              orderInt: 0,
            ),
          );

      final ParsedData data = DataImporter.parse(v3Document);
      final ImportSummary summary = await DataImporter.merge(
        data,
        const ImportSelection(medUids: {'uid-1'}),
        database,
      );

      expect(summary.events, 0);
      expect(await database.select(database.events).get(), hasLength(1));
    });

    test('category toggles disable whole sections', () async {
      final AppDatabase database = _newDatabase();
      final ParsedData data = DataImporter.parse(v3Document);

      final ImportSummary summary = await DataImporter.merge(
        data,
        const ImportSelection(
          medUids: {'uid-1'},
          events: false,
          moods: false,
          reminders: true,
        ),
        database,
      );

      expect(summary.meds, 1);
      expect(summary.events, 0);
      expect(summary.moods, 0);
      expect(await database.select(database.events).get(), isEmpty);
      expect(await database.select(database.moods).get(), isEmpty);
    });

    test('an empty selection writes nothing', () async {
      final AppDatabase database = _newDatabase();
      // Everything references a medication: with no medication selected
      // there is nothing that can be written (medication-agnostic data is
      // covered by the other merge tests).
      final ParsedData data = DataImporter.parse(<String, dynamic>{
        'meds': <Map<String, dynamic>>[
          {'name': 'Ibuprofen', 'dose': 500, 'unit': 'mg', 'uid': 'uid-1'},
        ],
        'events': <Map<String, dynamic>>[
          {
            'uid': 'uid-1',
            'iso8601_date': '2024-01-15T08:00:00.000',
            'quantity': 1,
          },
        ],
        'reminders': <Map<String, dynamic>>[
          {
            'enabled': 1,
            'recurrent': 0,
            'time': '2024-01-15T08:00:00.000',
            'days': null,
            'med_uid': 'uid-1',
          },
        ],
      });

      final ImportSummary summary = await DataImporter.merge(
        data,
        const ImportSelection(medUids: {}),
        database,
      );

      expect(summary.isEmpty, isTrue);
      // The event and the reminder reference the unselected medication.
      expect(summary.skipped, 2);
      expect(await database.select(database.meds).get(), isEmpty);
      expect(await database.select(database.events).get(), isEmpty);
      expect(await database.select(database.reminders).get(), isEmpty);
    });
  });
}
